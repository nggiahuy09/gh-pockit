# ADR 0049 — A scheduler runs the engine on four triggers, and sign-out waits for it

## Status

Accepted — 2026-12-06 (W14 Flex). Builds on ADR-0047 (the cycle) and ADR-0042 (sign-out). W19 adds a timer for retry delays and the
backoff.

## Context

After W14 T4–T6 the engine worked and nothing called it: no write reached the server outside a test. Three questions came with wiring it.
When should a cycle run? What happens to a write made while one runs? And sign-out wipes the outbox, so what if a cycle is in flight then?
(W13 left "cancel the sync on sign-out" to W14.)

## Decision

1. **`GPSyncScheduler`** (`core/sync/sync_scheduler.dart`): `request(reason)` and `whenIdle()`. `GPEngineSyncScheduler` is the one
   implementation. It is registered with the engine, for a remote config only, so a local-only build has no scheduler and nothing syncs.
2. **One more cycle, shared.** A request while a cycle runs gets one cycle right after it, and every request made meanwhile shares it. The
   engine's own single flight (ADR-0047) would hand back the running cycle, which may have made its last read before the write that asked:
   that write would then wait for the next trigger. A burst of writes costs at most one cycle running and one waiting. There is no debounce,
   so no timer to fake in tests.
3. **Four triggers**, all fire-and-forget through `trigger(reason)`, which logs a failed cycle rather than throwing:
   - `appStarted`, in `bootstrap` after the session restore, the claim and the backfill, which fill the outbox;
   - `appResumed`, from an `AppLifecycleListener`;
   - `mutationCreated`, from `GPSyncQueueRepository.watchEnqueued()`, a Drift insert notification on `sync_mutations`. Only an insert fires
     it. A fold into an unsent mutation is an update, and so is every write the push makes (`markSending`, `scheduleRetry`, `acknowledge`'s
     delete), so a cycle never triggers itself. The notification can fire inside the enclosing transaction, before it commits. That is safe:
     Drift has one connection, so the read it starts waits for the transaction and never sees a rolled-back row (tested).
   - `manualRefresh`, from **Sync now** on the Settings sync card: `SyncNowBloc` → `SyncNowUseCase`, which answers how many changes the
     server would not take (conflicts + refusals). A cycle that stopped early answers its `GPFailure` (ADR-0048), a local database error
     `GPDatabaseFailure`. The snackbar replaces the previous result instead of queueing behind it.
4. **Sign-out waits, it does not cancel.** `SignOutUseCase` awaits `whenIdle()` before it counts. A batch in flight is still in the outbox
   until answered, so counted mid-cycle it blocks the sign-out for nothing, and a wipe under it would leave its answers nothing to land on.
   Aborting the request undoes nothing: it may already have landed. The wait is bounded by the push timeout (30 s per batch, ADR-0046).

## Consequences

- Every write reaches the server without a tap: a cycle per committed write, coalesced while one runs.
- **A retried batch waits for the next trigger.** A push that got no answer is due again in 30 s, or in 30 min if refused (ADR-0048), but
  nothing wakes the scheduler at that time. A resume, a new write or Sync now does. W19 adds the timer, with the backoff.
- Signed out with only `'local'` rows, the outbox is empty (ADR-0044), so a trigger reads nothing and sends nothing: no 401s while signed out.
- A sign-out started during a long first sync (a 50k claim) waits for the whole cycle. Acceptable: the alternative counts rows that are
  about to leave.
- `connectivityChanged` and `backgroundTask` stay unused: connectivity is only a signal (CLAUDE.md §7), and the next resume or write
  covers it until W19 / the background task.

## Alternatives rejected

- **Call the scheduler from each repository write.** Fourteen write paths plus the seeder and the claim, each a place to forget. The
  insert notification covers them all, and the claim's whole batch fires once.
- **A debounce timer on writes.** It saves little over "one running, one waiting", and adds a timer every sync test would have to fake.
- **Put the extra cycle in the engine.** The engine's contract is one cycle per call (ADR-0047). When to run belongs to the caller.
- **Cancel the sync on sign-out.** See 4.

## How it is validated

- `sync_scheduler_test.dart` (real engine, queue and repositories, `FakeSyncRemote`): a request during a running cycle gets one shared
  extra cycle; started, a write syncs and the acknowledge starts nothing more; a burst of four writes costs two cycles; `whenIdle` waits
  for the running and the waiting cycle; `trigger` logs a failed cycle and the next request still runs; a push with no answer still goes
  idle.
- `drift_sync_queue_repository_test.dart`: `watchEnqueued` fires for a new mutation and a whole claim (once), never for a fold or any
  push write; a read it starts sees the row only after commit, and nothing after a rollback.
- Use cases: Sync now answers conflicts + refusals, a cycle's failure, a database failure; sign-out waits for an in-flight cycle before
  counting or wiping. `SyncNowBloc`: running → done / error, and runs again on the next tap. Settings: Sync now in English, a count and a
  failure in Vietnamese.
- They bite: without the shared extra cycle, two scheduler tests fail; without the wait, the sign-out test fails; without the insert
  filter, the "never for a push" test fails.
- Not checked on a device yet: that is the W14 Flex manual test.
