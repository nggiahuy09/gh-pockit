# CLAUDE.md

> Repo memory for Claude Code. Read this file before doing anything in this repo.
> Full source: `docs/blueprint.md`. This file is the condensed **binding** version — on conflict, the blueprint wins on intent, CLAUDE.md wins on convention.

---

## 1. Project

**Finance App** — an **offline-first** personal finance app written in Flutter.

The goal is **not** "ship a working expense tracker". The goal is to prove the ability to design and maintain a Flutter client with a **complex data architecture that stays reliable when the network cannot be trusted**.

So whenever there is a choice between:

| High priority                   | Low priority      |
| ------------------------------- | ----------------- |
| A correct sync engine           | One more screen   |
| Migration tests                 | Nice animations   |
| Idempotency                     | Multi-currency    |
| 50k-row benchmarks              | AI features       |
| An ADR explaining the trade-off | Raw feature count |

→ always take the left column.

**Platform:** Android first, iOS later. No macOS/Web support until the core is solid.

---

## 2. Golden rules (never violate)

1. **The local DB is the source of truth for the UI.** The UI reads Drift streams and never reads a network response directly.
2. **Money is `int` minor units.** No `double`, no `num`, no exceptions. Use the `Money(minorUnits, currencyCode)` value object.
3. **The entity write and the outbox mutation must commit in the SAME DB transaction.** Split them and a crash in between means data that never syncs.
4. **IDs are generated client-side (UUID v4/v7).** Never wait for the server to hand back an ID. One exception: a row every device _seeds_ (the default categories) takes a deterministic v5 of its owner + key, so two devices mint the same id offline (ADR-0002 amendment). Anything a user creates stays v7.
5. **Delete = soft delete** (`deleted_at`) for every synced entity. Hard delete is only for internal tables such as `sync_mutations`. One
   exception: discarding the **device's own copy**, never a user's delete, and never enqueued: the sign-out wipe of the owner's rows
   (ADR-0042) and the claim dropping a never-synced duplicate seed (ADR-0040). The server's rows are untouched by both.
6. **Never delete a mutation before a successful response arrives.** Deleting early loses data on timeout.
7. **Never wipe the database on a schema change.** Write a real migration plus a migration test. (Only exception: Phase 0–1, before there is real seed data.)
8. **The presentation layer must not import** `dio`, `drift`, `supabase`, or any DTO.
9. **Never log financial payloads** (amount, note, email, token). Log id + entity type + error code only.
10. **Every architectural decision gets one ADR** in `docs/adr/`. No ADR means the decision does not exist yet.

---

## 3. Architecture

**Feature-first + Clean-Architecture-inspired + offline-first Repository.**

Dependency direction (one-way, never reversed):

```
Presentation → Domain ← Data
                 ↑
              Core/Infra
```

```mermaid
flowchart TD
    UI[Widgets] --> SM[BLoC]
    SM --> UC[Use Cases]
    UC --> RP[Repository Interface - domain]
    RP -.implemented by.-> RI[Repository Impl - data]
    RI --> DAO[Drift DAO]
    RI --> RDS[Remote DataSource]
    RI --> OB[Outbox / SyncQueueRepository]
    OB --> SE[Sync Engine]
    SE --> RDS
    SE --> DAO
```

### Layer contract

| Layer          | May contain                                                                                                                                                  | Must not contain                         |
| -------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------ | ---------------------------------------- |
| `presentation` | Page, View, Widget, BLoC, UI model                                                                                                                           | SQL, Dio, DTO, sync logic, repo calls    |
| `domain`       | Entity, Value Object, Repository _interface_, UseCase, Failure                                                                                               | Any Flutter import (ideally), DTO, Drift |
| `data`         | Repository impl, DAO, DTO, Mapper, RemoteDataSource                                                                                                          | Widget, BuildContext                     |
| `core`         | Database, network client, sync coordinator, logger, secure storage, `GPClock`, `GPUuidGenerator`, connectivity — every type here is `GP`-prefixed, see below | Business rules of any specific feature   |

**Presentation reaches the domain only through use cases, which a BLoC builds itself** (ADR-0013). A BLoC calls use cases, never a repository method, so every write goes through its rule (`deleteAccount` only via `DeleteAccountUseCase`). It builds them in field initializers from repositories resolved through `getIt`; its constructor takes only what the screen hands it. Use cases are not registered in DI, take repositories through their constructor and never touch `getIt`. A use case that only forwards one call (`WatchTransactionsUseCase`) is fine. Rules that need another row still live in use cases (ADR-0010). A use case is `with GPUseCase<XInput, Output>` (or `GPStreamUseCase`) and is called as `execute(XInput(...))`; the input implements `GPLoggable` with ids only (ADR-0020).

**Blocs, never Cubits; the Page provides, the View lays out** (ADR-0020). A bloc registers one `on<FeatureEvent>` per transformer group (`sequential` for requests, `restartable` for watches) with an exhaustive `switch` delegating to `_xHandler`s, and starts itself in its constructor. Lists use one state class per transition (`XInitState` / `XLoadingState` / `XLoadedState` / `XLoadErrorState`); field-heavy forms are single-state with a `status` enum and a private `_copyWith`. A Page only provides the `BlocProvider`; the View holds the layout, the listeners and the navigation; snackbars and navigation come from listeners, never from the bloc.

### The three-model rule

`DTO` ≠ `Domain Entity` ≠ `DB Row`. Three distinct things, each with its own mapper. Never share one `Transaction` class across all three.

### Naming — the `GP` prefix

Types in `core/` and shared widgets carry a `GP` prefix. Nothing else does.

| Prefixed                                                                         | Not prefixed                                                                         |
| -------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------ |
| everything in `core/` — `GPClock`, `GPUuidGenerator`, `GPAppLogger`, `GPFailure` | domain entities and value objects — `TransactionEntity`, `AccountEntity`, `Money`    |
| shared widgets in `core/widgets/` — `GPButton`, `GPMoneyText`, `GPEmptyState`    | DTO / row / mapper — `TransactionDto`, `TransactionRow`, `TransactionMapper`         |
| the root widget — `GPApp`                                                        | BLoC, page, use case, repository — `TransactionListBloc`, `CreateTransactionUseCase` |

Rules:

- **Types only** (class, enum, mixin, typedef, extension). Top-level functions and constants keep plain names: `configureCoreDependencies()`, `redactSensitiveFields()`.
- **File names never carry it.** `core/utils/clock.dart` holds `GPClock`. The path already says whose code it is; `gp_` on every file only makes imports longer.
- **Test doubles of core types stay unprefixed** — `FakeClock`, `RecordingLogger`. They never leave `test/`, so they collide with nothing.
- **An entity in `domain/entities/` carries an `Entity` suffix — on the class _and_ on the file.** `AccountEntity` in `account_entity.dart`, and its
  test in `account_entity_test.dart`. This is the one place a suffix is mandatory rather than optional, because it is the one place the three-model
  rule bites: `AccountEntity` / `AccountDto` / `AccountRow` are three names a reader tells apart in an import list, where a bare `Account` reads like
  whichever of the three the surrounding file happens to be about. It is also why the file name carries it here and nowhere else — `account.dart`,
  `account_dto.dart` and `accounts_table.dart` sitting in one editor's tab bar is exactly the confusion the suffix removes.
- **Feature widgets end in `Widget`** (`AccountBalanceCardWidget` in `account_balance_list_widget.dart`); shared ones keep `GP` and no suffix. Helpers on a
  type are `<type>_extension.dart` (`AccountTypeExtension`), a shared enum is `<name>_enum.dart`, user-facing text comes from `getTitle(locale)` /
  `getMessage(locale)`, events are `{Noun}{Verb}Event`.
- **The suffix stops at "is it an entity".** Not at the folder: an enum or value object living beside them takes no suffix — `AccountType` stays
  `AccountType` in `account_type.dart`, because it is a type discriminator, not a thing with identity. Nor does anything in `domain/repositories/`
  or `domain/usecases/`: `AccountRepository` and `CreateTransactionUseCase` already say what they are.

Why only `core/`: those are the types shared by every feature, and the ones whose obvious names are already taken — `Clock` by `package:clock` (a transitive dep of `flutter_test`), `LogRecord` and `LogLevel` by `package:logging`. The prefix removes the `import as` gymnastics, and inside a `build()` it separates our widgets from Material's at a glance. Prefixing `GPTransaction` would add noise without adding information: the folder and the three-model suffix already say what it is.

---

## 4. Folder structure

```
lib/
├── app/            # app.dart, bootstrap.dart, router/, theme/, di/
├── core/           # bloc/ database/ network/ sync/ security/ error/ logging/ localization/ utils/ widgets/
├── features/
│   ├── auth/       # data/ domain/ presentation/
│   ├── accounts/
│   ├── transactions/
│   │   ├── data/          # tables/ daos/ datasources/ dto/ mapper/ repositories/
│   │   ├── domain/        # entities/ repositories/ usecases/
│   │   └── presentation/  # bloc/ pages/ widgets/
│   ├── categories/ budgets/ analytics/ receipts/ recurring/ settings/
│   ├── dashboard/  # /home — balances + recent transactions (blueprint §7.1); separate from analytics/ (charts, P6)
└── main.dart

test/               # mirrors the lib/ structure
docs/
├── blueprint.md
├── system-design.md
├── adr/            # 0001-xxx.md
├── patterns/       # portable notes, not Pockit-specific (keep names generic)
├── proposals/      # feature designs not on the roadmap yet; nothing in one is decided until its ADR is written
└── benchmarks/
supabase/           # the server: config.toml, migrations/ (schema, ADR-0033), tests/database/ (pgTAP)
```

Layer-first layouts (`lib/screens/`, `lib/services/`, `lib/models/`) are **forbidden**.

---

## 5. Tech stack (pinned versions, do not auto-upgrade)

| Concern          | Package                                     | Version snapshot 2026-09-06 |
| ---------------- | ------------------------------------------- | --------------------------- |
| Navigation       | `go_router`                                 | 17.2.3 ⚠️                   |
| Localization     | hand-written + `flutter_localizations`      | SDK (ADR-0004)              |
| State            | `flutter_bloc`                              | 9.1.1                       |
| DI               | `get_it`                                    | 9.2.1                       |
| Local DB         | `drift` + `drift_flutter`                   | 2.31.0 / 0.2.8 ⚠️           |
| Codegen          | `build_runner` + `drift_dev`                | 2.15.1 / 2.31.0             |
| HTTP             | `dio`                                       | 5.11.1                      |
| Backend          | `supabase` (pure Dart, not `_flutter`)      | 2.16.1 (ADR-0038)           |
| Immutable        | `freezed`, `json_serializable`              | — / 6.14.1                  |
| Equality         | `equatable`                                 | 2.1.0 (ADR-0020)            |
| Annotations      | `meta`                                      | 1.16.0                      |
| Secure storage   | `flutter_secure_storage`                    | 10.3.4 (ADR-0039)           |
| Biometric        | `local_auth`                                | 3.0.2                       |
| Connectivity     | `connectivity_plus`                         | 7.3.1                       |
| Background       | `workmanager`                               | —                           |
| UUID             | `uuid`                                      | 4.6.0                       |
| Charts           | `fl_chart`                                  | 1.2.0                       |
| OCR              | `google_mlkit_text_recognition`             | 0.17.1                      |
| Crash            | `sentry_flutter`                            | 9.29.0                      |
| Test             | `mocktail` 1.0.5, `bloc_test`, `patrol`     | — / `bloc_test` ⚠️          |
| HTTP fake (dev)  | `http` (`MockClient`)                       | 1.6.0 (ADR-0038)            |
| Device benchmark | `integration_test` + `flutter_driver` (dev) | SDK (ADR-0026)              |
| Server schema    | Supabase CLI + pgTAP, Docker via OrbStack   | CLI 3.0.0 (ADR-0033)        |

**Localization note:** do NOT use `gen_l10n`/ARB as blueprint §47 suggests — strings are hand-written in `core/localization/` (ADR-0004). Adding a string means adding a getter to `GPLocaleBase` and implementing it in **both** `GPLocaleEn` and `GPLocaleVi`; missing either one is a compile error, and that is the trade-off being bought. The domain carries no message: a `Failure` carries a type, and presentation maps it to `l10n.error.*`.

**Version pins vs the SDK pin:** `.fvmrc` pins Flutter 3.35.6 / Dart 3.9.2, and three rows above are held back by it — `go_router` (17.3+ needs Dart ≥3.10, 18.x needs ≥3.12), `very_good_analysis` (11.0.0 needs ≥3.10) and **Drift** (`drift` 2.33+ and `drift_flutter` 0.3+ both need ≥3.10, so 2.31.0 / 0.2.8 are the ceiling — W2 T2 found this; the earlier `2.34.x / 0.3.x` here simply does not resolve). One dev dependency is not held back but **absent**: `bloc_test` depends on `package:test`, every `test` that accepts the `test_api 0.7.6` `flutter_test` pins needs `analyzer <8`, and `build_runner` 2.15.1 needs `analyzer >=8` — so BLoC tests read `bloc.stream` with `flutter_test` (W5 T2 found this). The SDK pin wins; revisit both when the SDK moves. Do not "fix" them by bumping to the number on pub.dev's front page — `pub get` will fail. See ADR-0003.

**Drift note:** do NOT add `sqlite3_flutter_libs` **directly** as older tutorials suggest. `drift_flutter` already brings it in transitively, and on this SDK that is version `0.5.42`, not the `0.6.0+eol` release — the EOL one is what Dart ≥3.10 would pull. Adding it by hand is how a project ends up pinning the EOL line by accident. For encryption, use the SQLite3MultipleCiphers build hook if needed.

**Before adding any new dependency**, you must be able to answer: (1) what problem does it solve, (2) what would it cost to do it ourselves, (3) is it still maintained, (4) does it affect native setup, (5) does it lock in the architecture. If you cannot answer, do not add it.

---

## 6. Database rules

- Store timestamps as `INTEGER` (epoch millis, UTC). Never store ISO strings.
- Every synced entity must have: `id`, `owner_id`, `created_at`, `updated_at`, `version`, `deleted_at`.
- Required indexes — each one is created **in the change that adds the first query reading it**, never ahead of it (ADR-0009):
  - `transactions(owner_id, occurred_at DESC)`
  - `transactions(account_id, occurred_at DESC)` — also carries `type, amount_minor, deleted_at`, so the balance query reads no table row (ADR-0027)
  - `transactions(destination_account_id, occurred_at DESC)` — the transfer-in side of every balance; carries the same three columns
  - `transactions(category_id, occurred_at DESC)`
  - `transactions(sync_status)`, `transactions(updated_at)` — P4, with the queries that filter on them
  - `sync_mutations(status, next_attempt_at)`; `UNIQUE sync_mutations(entity_type, entity_id) WHERE status = 'pending' AND attempt_count = 0` — at most one unsent mutation per entity; `sync_mutations(entity_type, entity_id)` — an entity's mutations leave in rowid order (ADR-0044)
- Balances are **never stored as a derived column** unless there is an explicit recompute strategy plus tests. Default: compute with an indexed aggregate query.
- Heavy queries run on a **background isolate** (Drift `driftDatabase(..., isolate)`).
- No N+1 queries. Use a JOIN or batch loading.
- **Delete = soft delete** on every synced table, and every live read filters `deleted_at IS NULL` (ADR-0031). The delete moves `updated_at`
  too, or the delta pull never sees it.

### On every schema change — in this order

A released version is frozen: once vN has shipped, even to TestFlight, its dump never changes, and the next change is vN+1. A device
already at vN never runs a step it believes it has, so a change slipped into a shipped vN never reaches it.

1. Edit the table under `lib/features/*/data/tables/`, then bump `schemaVersion` in `lib/core/database/database.dart`.
2. Dump `drift_schemas/drift_schema_vN.json` and commit it (§9). It is the fixture every later migration test starts from, and without it
   vN can never be tested again.
3. Regenerate `lib/core/database/database.steps.dart` and the typed fixtures in `test/core/database/generated/` (§9).
4. Add `fromNToM` to `migrationSteps` in `database.dart`, using only `schema.*`. The table classes describe the newest version, and an old
   step that reads them gets the wrong shape (ADR-0029). Create every new index by hand, because `createTable` skips `@TableIndex`.
5. Every step runs in one transaction (`_commitAt`, ADR-0029). It cannot `VACUUM`, and `PRAGMA foreign_keys` does nothing inside one,
   so a table rebuild with foreign keys off turns them off before `_commitAt`.
6. Test it in `test/core/database/migration_test.dart`:
   - `migrateAndValidate` from vN−1 and from v1;
   - rows written at vN−1 through `vN-1` survive, column for column;
   - the v1 → vN chain writes the new entity's rows too.
7. If the step rebuilds an index or rewrites rows over a big table, measure it at 50k (host tier, ADR-0026), and put the first-launch
   cost in the ADR.
8. Never wipe (golden rule 7). Update the schema row in §14.

### The server copy (ADR-0033)

- Same tables, columns and names as the local ones, minus `sync_status`. A `TEXT` id is a `uuid`, every `INTEGER` a `bigint` (timestamps
  stay epoch milliseconds), the owner a `uuid` referencing `auth.users` `on delete cascade`. No column defaults.
- Stricter than local, on purpose: vocabulary CHECKs on `type`, foreign keys scoped to the owner (`(id, owner_id)`), named table-level
  constraints, and RLS on in the migration that creates the table.
- Access (ADR-0034): the primary key is `(owner_id, id)`. Each table revokes everything from `anon` and `authenticated`, grants
  `select, insert, update` to `authenticated`, and has three policies on `owner_id = (select auth.uid())`, none for delete. A new `public`
  table repeats all of it, or `owner_access.test.sql` fails.
- Stamps (ADR-0036): triggers own `version` (1, then + 1) and `updated_at` (`greatest(clock ms, owner's newest + 1)`, under a per-owner
  lock held to commit, so the pull cursor never passes a later commit). The columns a local `toPatch` leaves out are refused once
  written (`23514`, `<table>_<column>_fixed`). A new synced table gets all three triggers.
- Push (ADR-0046): one `public.push_mutations(jsonb)`, `SECURITY INVOKER`, EXECUTE for `authenticated` only. `create` inserts if absent and
  never writes a row that is there (`applied` when it equals the payload at its base, else `conflict`); `update` / `delete` write only
  the `toPatch` columns at `payload.version`; one savepoint per mutation, class 22 / 23 rejected by name. A new synced table adds its branch there, and its cases to `push_mutations.test.sql`.
- Indexes (ADR-0035): each synced table has `(owner_id, updated_at, id)` for the delta pull, and nothing else beyond its keys. The pull's
  query shape is pinned by `delta_pull.test.sql`; a new index on a table that holds data is built `CONCURRENTLY`, outside a migration.
- One migration per change in `supabase/migrations/` (`supabase migration new`). Once pushed, a migration is frozen, like a shipped vN.
- From P4 on, a change to a synced local table changes the server in the same PR, and the shape test in
  `supabase/tests/database/` with it.

---

## 7. Sync rules

The sync cycle:

```
acquire lock → push pending mutations → pull delta (cursor) → apply inside a DB transaction → persist cursor → release lock
```

- **Single-flight:** only one sync runs at a time. A duplicate trigger returns the in-flight future.
- **Sync reasons:** `appStarted`, `appResumed`, `manualRefresh`, `connectivityChanged`, `backgroundTask`, `mutationCreated`.
- **The idempotency key** belongs to the mutation and never changes across retries.
- **Retry:** exponential backoff + jitter. Retryable = network/timeout/5xx/429. Non-retryable = 4xx validation/auth (except 401, which has a refresh flow).
- **Conflict:** optimistic versioning. The client sends `baseVersion`; the server runs `UPDATE ... WHERE version = ?`; affected rows = 0 means conflict.
- **Cursor-based pull**, never a client wall-clock timestamp (clock skew).
- `connectivity_plus` is only a **signal**, not the truth. Having connectivity ≠ having internet. Always let the real request decide.

---

## 8. Testing

| Kind        | Required for                                                       |
| ----------- | ------------------------------------------------------------------ |
| Unit        | Money, domain validation, retry policy, conflict resolver          |
| Repository  | Every repository impl, using an in-memory Drift DB                 |
| DB          | Aggregate queries, index behaviour                                 |
| Migration   | **Every** schema version bump, with a fixture of the old DB        |
| Sync engine | offline→online, app kill mid-sync, duplicate push, conflict, retry |
| BLoC        | Non-trivial state machines, via `bloc.stream` (no `bloc_test`, §5) |
| Widget      | Loading/error/empty states                                         |
| Integration | Golden path offline→sync→multi-device                              |

Sync engine tests must use a **fake clock** and a **fake remote**, never a real `Future.delayed`.

Test doubles are hand-written `final class`es extending the abstract type (no mocking library); read a result the test expects to succeed with
`okValue(result)` from `test/helpers/results.dart`, never an `as GPOk<T>` cast.

---

## 9. Commands

```bash
# setup
flutter pub get
# `--delete-conflicting-outputs` was REMOVED in build_runner 2.15 — passing it only prints a warning.
# `dart format` must follow: the generator writes at 80 columns, the repo formats at 180, and
# `dart format` has no exclude option, so the pre-commit hook fails on generated files otherwise.
dart run build_runner build && fvm dart format .
dart run build_runner watch                                # while developing

# quality gate (the pre-commit hook runs the first two; see .githooks/pre-commit)
fvm dart format --output=none --set-exit-if-changed .   # drop --output=none to rewrite files in place
fvm dart analyze --fatal-infos                          # without --fatal-infos the strict lint set does nothing
fvm flutter test

# enable the hook (once per clone; git does not enable it for you)
git config core.hooksPath .githooks

# coverage
flutter test --coverage && genhtml coverage/lcov.info -o coverage/html

# drift schema (migration workflow)
dart run drift_dev schema dump lib/core/database/database.dart drift_schemas/
dart run drift_dev schema steps drift_schemas/ lib/core/database/database.steps.dart          # one schema per version for the steps (ADR-0029)
dart run drift_dev schema generate --data-classes --companions drift_schemas/ test/core/database/generated/   # typed fixtures per version

# server schema (ADR-0033) — needs Docker (OrbStack) running; the hosted commands need `supabase login` + `supabase link` once
supabase db start                    # local Postgres with the auth schema; applies supabase/migrations/
supabase migration new <name>        # a new file; never edit one that has been pushed
supabase db reset                    # replay every migration from scratch
supabase test db                     # pgTAP: supabase/tests/database/
bash supabase/tests/concurrency/commit_order.sh   # two sessions racing a pull, local stack only (ADR-0036)
supabase test db --remote            # the same suite on dev, inside begin … rollback; it leaves nothing behind
supabase db push --remote            # to the linked dev project; CLI 3.x targets the local stack without --remote
docker exec -i supabase_db_gh-pockit psql -U postgres -d postgres -v ON_ERROR_STOP=1 -f - < supabase/benchmarks/delta_pull.sql   # 500k rows, rolled back

# benchmark (docs/benchmarks/README.md; ADR-0025, ADR-0026) — a DATASET run opens its own DB file, never the real one
fvm flutter test test/benchmark --dart-define=DATASET=50k  # queries, on the host → build/benchmarks/queries-50k.md
fvm flutter drive --profile --keep-app-running --no-dds --driver=test_driver/integration_test.dart --target=integration_test/app_benchmark_test.dart --dart-define=DATASET=50k -d <phone>
fvm flutter run --profile --trace-startup --dart-define=DATASET=50k -d <phone>   # cold start → build/start_up_info.json

# run — dev is the default flavor; prod only by name (ADR-0032). env/*.json is gitignored: `cp env/example.json env/dev.json` once per clone
fvm flutter run --flavor dev --dart-define-from-file=env/dev.json
fvm flutter build ios --release --flavor prod --dart-define-from-file=env/prod.json   # the id that holds real data on the iPhone
```

---

## 10. Git & PR

### Branch model

| Branch      | Role                                                                                         | Receives                | Green        |
| ----------- | -------------------------------------------------------------------------------------------- | ----------------------- | ------------ |
| `main`      | Release. Tagged.                                                                             | PR from `dev` **only**  | always       |
| `dev`       | **Staging / integration.** AB-test and manual-QA builds are cut from here.                   | PR from any work branch | always       |
| work branch | The actual work. Naming: `task/W<n>`, `feat/<epic>-<slug>`, `fix/…`, `chore/…`, `docs/adr-…` | —                       | before merge |

- **Nothing is pushed directly to `dev` or `main`.** Always a PR, always green CI.
- A work branch never targets `main`. `main` only ever sees `dev`.
- **Never rebase or force-push `dev` or `main`.** Both are shared, and `dev` is the ref an
  AB-test build points at — rewriting it invalidates a build somebody is already testing.
- `dev` is staging, not a scratchpad: it must stay green, because a red `dev` means there is
  nothing to cut a test build from.

### PR cadence — one PR per week, at the end of the week

A work branch is pushed early and often, but its PR is opened **once the week's tasks are
done**, not per task. `task/W2` collects T2…T6 plus the flex work and becomes a single PR into
`dev` at the end of the week.

The cost is real and worth stating: **CI does not run during the week.** `.github/workflows/ci.yml`
triggers on PRs into `main`/`dev` and on pushes to them — a push to `task/W<n>` triggers nothing.
So between Monday and the PR, the only gate is the local one:

```bash
fvm dart format --output=none --set-exit-if-changed .   # what .githooks/pre-commit runs
fvm dart analyze --fatal-infos                          # likewise
fvm flutter test                                        # the hook does NOT run this — run it yourself
```

Two consequences to keep in mind rather than rediscover:

- The hook checks format and analyze only. **Tests are on you all week.** A branch that has not
  had `fvm flutter test` run on it is not ready for Friday.
- Anything that only breaks on a clean clone — a generated file that was never committed, a
  missing asset, a dependency that resolves differently on Linux — stays invisible until the
  PR. When a week touches codegen or dependencies, open the PR as a **draft** early instead of
  waiting; a draft PR runs the same CI.

### Merge strategy

- work branch → `dev`: **merge commit** (`--no-ff`). The per-task commits are the deliverable
  (one week = T2/T3/T4, each a distinct decision); squashing them into `chore: week N` destroys
  exactly the history this repo exists to show.
- `dev` → `main`: **merge commit**, then tag the release. Same reason one level up — a squash
  here flattens a whole phase into one commit.
- Squash is the **exception**, only for a genuinely messy WIP branch (a dozen `fix typo`
  commits). Say so in the PR when you use it.

### Rules

- Commit: Conventional Commits (`feat(sync): add durable outbox`)
- Every PR must have: **What / Why / Architecture impact / Screenshots / Testing / Risks**
- CI gate: format → analyze → test → build (a debug APK of the dev flavor, built with the empty `env/example.json`). Runs on every PR into `main` / `dev` and on every
  push to them (`.github/workflows/ci.yml`) — and **nowhere else**, see the PR cadence above.
- Branch protection required on **both** `main` and `dev`: require a PR, require the
  `format → analyze → test` check, no force push, no deletion.

---

## 11. Definition of Done

A feature is Done only when **all** of these hold:

- [ ] Domain rule implemented and validated in the domain layer
- [ ] Local persistence implemented
- [ ] Sync behaviour **decided and documented** (including when the decision is "does not sync")
- [ ] Loading / error / empty states have UI
- [ ] Unit tests for the logic that matters
- [ ] Migration written if the schema changed, plus a migration test
- [ ] Zero analyzer warnings
- [ ] Naming follows §3 — a new type in `core/` or `core/widgets/` is `GP`-prefixed, a new entity in `domain/entities/` is `Entity`-suffixed in class and file
- [ ] Docs/ADR updated

---

## 12. Anti-patterns — reject on sight in review

1. **API-driven UI**: a widget calls the API and renders the response. → It must go through the local DB.
2. **Pass-through repository**: the repo just forwards to the datasource and adds nothing. → The repo must own the outbox, mapping, and policy.
3. **DTO = Entity = Row** sharing a single class.
4. **God BLoC**: one BLoC handling list, filter, form, sync, and analytics.
5. **`bool isOnline`** deciding whether to write locally or remotely. → Always write locally first.
6. **Deleting a sync mutation after sending the request but before the response arrives.**
7. **Client timestamps as absolute truth** for ordering.
8. **Hard-stored derived balances** with no recompute strategy.
9. **`double` for money.**
10. **The UI parsing raw OCR text.** → The parser belongs in domain/data.
11. **Day-one over-engineering**: 200 interface files before a single use case runs.
12. **A new type in `core/` without the `GP` prefix** — or the reverse, a `GPTransaction` entity in `domain/`. Both break §3, and the second one means the prefix has stopped carrying information.

---

## 13. When working in this repo, Claude should

- **Follow `docs/coding-style-flutter.md`** for code style. It is binding wherever this file is silent; on a conflict this file wins, and the calls
  made so far — what applies, what does not, and why — are in ADR-0020.
- **Ask before adding a new dependency** or changing the architecture.
- When asked to implement a feature: read the matching section of `docs/blueprint.md` first, then write code.
- Write code in this order: domain entity → repository interface → DAO/drift table → repository impl → use case → BLoC → UI. Never jump straight to the UI.
- Name new types by §3 **before** writing them, not in a rename pass afterwards: anything landing in `core/` or `core/widgets/` gets `GP`; entities, DTOs, rows, mappers, BLoCs, pages and use cases do not. An entity also takes an `Entity` suffix on both the class and the file (`AccountEntity` in `account_entity.dart`), and only an entity does. If a name would collide with a package or with Flutter (`Clock`, `LogRecord`, `Card`, `Route`), that is a signal it belongs in `core/` with the prefix — not a reason to invent a synonym.
- Always include tests in the same PR. Never "tests later".
- When touching the schema: call out the `schemaVersion` bump, the migration, and the fixture test. Never wipe the DB unilaterally.
- When a trade-off is unclear: propose two options with their consequences, let the user choose, then write the ADR.
- Explain the _why_ briefly. Do not re-teach Flutter basics.
- **Comment only what a normal read of the code would not give you**: tricky logic, magic values, non-obvious flow, code that looks wrong on purpose, a
  contract the signature cannot show. One line where possible. No dartdoc essays, no history or week/task provenance, nothing a name or a test name already
  says — rationale belongs in the ADR or the ROADMAP spec, and a one-line `ADR-00xx` pointer is all the code needs. Same for config files.

---

## 14. Current status

> Update whenever a phase completes. Week-by-week detail lives in `ROADMAP.md`.

| Field                | Value                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                               |
| -------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Current phase        | **P3 — Backend + Auth** (P2 done in code; `v0.1-local` and `v0.2-db` not tagged yet — both need the `dev` → `main` PR)                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                              |
| Week                 | **W14 started early** (07–13/12): Flex — `GPSyncScheduler` runs the engine on `appStarted`, `appResumed`, every queued mutation (Drift insert notification) and **Sync now** in Settings; a request during a cycle gets one shared extra cycle; sign-out waits for the scheduler to go idle instead of cancelling (ADR-0049). Left: the manual test on a device, a timer for retry delays (W19). Review fixes — the queue no longer returns a child whose parent's `create` cannot go, and the engine reads deeper instead of stopping, so one refused parent no longer blocks every later write (ADR-0047 amended); a `create` that finds its row never writes it, so a second device's untouched seed no longer overwrites a rename or delete (migration `20261206090825`, on dev; ADR-0046 amended). T6 push tested end to end with only the HTTP server faked (real data source, postgrest, codec): success, socket, HTML 502, 503, 401, 404, 403, one row rejected in a batch. T5 push errors classified — `retryable` (network, timeout, 5xx, 429, deadlock → 30 s), `unauthenticated` (401, expired JWT, `42501` → due at once), `refused` (other 4xx, malformed answer → 30 min); a thrown push never fails its batch, `GPSyncReport.failure` says why the cycle stopped, `GPServerFailure` new (ADR-0048, ADR-0047 amended). T2 push contract — `GPSyncRemoteDataSource.push` sends one batch per `push_mutations` RPC, one `applied` / `conflict` / `rejected` answer per mutation, a malformed answer refused whole, no retry, 30 s timeout (ADR-0046). T3 the server function: insert-if-absent then a version-checked update of the `toPatch` columns, a savepoint per mutation, ≤ 64 per batch, on dev since 28/11 (ADR-0046 amended). T4 `GPSyncEngine` v0, push only: batches of ≤ 64, `acknowledge` deletes the mutation and stamps the row (version, `updated_at`, `synced`) in one transaction, a write made in flight is rebased, no answer → 30 s and stop, a transaction waits behind its parent's queued `create`, orphans reset on the first cycle (ADR-0047, ADR-0044 amended). **W13** (30/11–06/12): T2 `sync_mutations` (`next_attempt_at` NOT NULL, `idempotency_key` UNIQUE, index `(status, next_attempt_at)`) + `sync_metadata`, schema v6 (ADR-0044). Plan locked 25/11 (A–E in ROADMAP). T3 `GPSyncMutation` + vocabulary in `core/sync/`, unknown values refused on read, `followedBy` folding, `baseVersion` = the payload's `version` (ADR-0044 amended). T4 `GPSyncQueueRepository` on Drift (throws, never `GPResult`; `markSending` re-reads; only in-flight answers settle), v6 + partial unique index (ADR-0044 amended). T5 every write path (12 + seeder + claim) enqueues in its own transaction, `'local'` rows queue nothing, a one-time launch backfill, sign-out counts the outbox and the wipe empties it (ADR-0044, ADR-0042, ADR-0040 amended). T6 the invariant checked after every step of a 3 × 300-step random walk, a crash before commit rolls back both on all 14 write paths; the queue hands out only each entity's oldest mutation, by rowid, v6 + entity index (ADR-0044 amended). Flex: ADR-0045 gathers the outbox rules; a transaction row shows a sync badge while `pending` (`TransactionSyncStatus`, `'local'` rows are `localOnly`). Left: freeze v6, the W13 PR. **W12** (23–29/11, started early 15/11) — T2 `AuthRepository` + `SupabaseAuthRepository` on the pure-Dart `supabase` client built in DI, GoTrue codes mapped to failures (wrong password and unknown email are one), sign-out always local, session in memory until T4; `env/<flavor>.json` names its flavor (`ENV_FLAVOR`) and the bootstrap refuses a mismatch before the DB opens; both keys empty = local-only, prod included until there is a prod project (ADR-0038). T3 sign-in / sign-up form, validation on the field one at a time (ADR-0016); T4 the session kept in the Keychain / Keystore, restored offline before the first frame, dropped after a reinstall, refresh paused in the background, `AuthBloc` (ADR-0039). Claim: one device owner in `settings` (`GPOwnerContext`, every watch follows it), the first sign-in moves `'local'` rows to the uid in one transaction with seeded categories re-derived, another account's device refused (ADR-0040). T5 sign-in optional: `/login`, `/register` outside the shell, guarded only themselves, `AuthBloc` above the router, a sync card in Settings; sign-up → claim → relaunch run on the simulator (ADR-0041). T6 sign-out refused while anything is unsynced (every account counts until push), else one transaction wipes the owner's rows children first, keeps `settings`, gives the device back to `'local'` and reseeds (ADR-0042). Appearance: system / light / dark in Settings, a `settings` key read before the first frame, device-local (ADR-0043). Flex: log audit clean, a guard test against `package:logging` listeners and prints, `session` / `jwt` redacted; Home greets "Xin chào". Left: the W12 PR; from W11, its PR; from W10, the `dev` → `main` PR and the tags |
| Lint baseline        | `very_good_analysis` 10.0.0, pinned file version, overrides in `analysis_options.yaml` (four for the coding style, ADR-0020)                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        |
| Line width           | 180 — `formatter.page_width` (CLI) + `dart.lineLength` (editor), the two must match                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                 |
| Drift schema version | 6 — `settings` + `accounts` + `categories` + `transactions` + `sync_mutations` + `sync_metadata`; v5 widens the two account indexes to cover the balance (ADR-0027); v6 adds the outbox and the sync state (ADR-0044), open until the W13 PR; v1–v6 dumped to `drift_schemas/`, every step, v1→v6 and v5→v6 with data tested                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        |
| Backend              | Supabase (ADR-0037). Dev project `pockit-dev`, Seoul (W11 T2): email/password on, sign-up open, _Confirm email_ off. Schema (W11 T3–T6): `accounts`, `categories`, `transactions`, PK `(owner_id, id)`, owner-only access, no client delete, delta-pull indexes, server-stamped `version` / `updated_at` in commit order. No prod project. Client: `supabase` 2.16.1, built in DI; empty env file = local-only (ADR-0038)                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                           |
| Latest ADR           | 0049 — a scheduler runs the engine on four triggers, and sign-out waits for it (06/12, W14 Flex); 0048 (+ 0046 / 0047 amended 06/12, W14 review) — a push that gets no answer is classified, and its batch is never failed (06/12, W14 T5); 0047 — the push cycle settles each answer and holds a child behind its parent (28/11, W14 T4); 0046 — a push is one RPC per batch, with one answer per mutation (28/11, W14 T2; amended T3); 0045 — local writes go through an outbox (27/11, W13 Flex); 0044 — the outbox and the sync state live in their own tables (25/11, W13 T2; amended T3–T6, 27/11)                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        |
| Blocker              | —                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                   |
