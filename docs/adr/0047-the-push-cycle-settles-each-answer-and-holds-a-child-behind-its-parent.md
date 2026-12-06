# ADR 0047 — The push cycle settles each answer on its own, and holds a child behind its parent

## Status

Accepted — 2026-11-28 (W14 T4, started early). The engine's first cycle, push only. T5 classifies the errors this ADR treats as one,
W15 adds the pull, W18 the idempotency table and the hardened single flight, W19 the retry policy.

## Context

T2 and T3 fixed what a batch looks like on the wire (ADR-0046). What was left is the loop around it: which mutations go in a batch, what
each answer changes locally, and what happens when no answer comes. Two questions were open from W13: a child (a transaction) can be due
while its parent (an account or category `create`) waits out a retry delay (ADR-0044, _Amended — T4_ and _T6_), and nothing called
`resetOrphans` yet.

## Decision

1. **`GPSyncEngine.synchronize(reason)`** in `core/sync/`, registered only for a remote config. It runs batches of at most 64
   (`maxPushBatchSize`) until the queue has nothing it can send, and returns a `GPSyncReport` of counts. The reason is logged, never
   branched on.
   - A second call while one runs gets the running one's future (CLAUDE.md §7). W18 tests three triggers at once against it.
   - The first call in a process runs `resetOrphans` before anything is sent: whatever is `processing` then was orphaned by a kill.
2. **Each answer settles its own mutation.**
   - `applied` → `GPSyncQueueRepository.acknowledge`, one transaction (ADR-0009, golden rule 3 in reverse): the mutation is deleted, the
     row takes `serverVersion`, and, when nothing else of that entity is queued, `serverUpdatedAt` and, on a transaction, `synced`.
   - `conflict` → `markConflict` with `version_conflict`. The row keeps its version: taking the server's would make the next local edit
     win without anyone choosing (W16 decides how a conflict resolves). The server row in the answer is not stored yet.
   - `rejected` → `markFailed` with the server's code, for Diagnostics.
3. **A write made while its entity was in flight is rebased.** Its payload still carries the base the earlier one was sent with, which
   the server has just moved past; sent as is, it would conflict with its own device. `acknowledge` rewrites its `version` to
   `serverVersion`. That is safe for the same reason folding is (ADR-0044 §4): it has never been sent, since only an entity's oldest
   mutation leaves the queue. The row keeps its own `updated_at` and stays `pending` until that write is answered too.
4. **No answer:** every mutation of the batch is rescheduled 30 s on, `push_failed`, its attempt already counted, its key unchanged, and
   the cycle stops. Only an `Exception` counts as no answer. An `Error` is a bug: it propagates, and its batch stays `processing` until
   the next launch resets it.
5. **A child waits behind its parent's `create`** (the open W13 question; the other option was to stop the cycle at the first error).
   - Before a batch, the engine reads which accounts and categories still have a `create` queued, in any state
     (`entityIdsAwaitingCreate`). A transaction whose account, destination or category is among them goes into the batch only behind
     that `create`. Otherwise it is held: pending, untouched, counted in the report.
   - A child due before its parent (the parent waited out a delay) is deferred to a second pass and sent behind the parent if the parent
     made the batch.
   - Only a queued `create` holds a child. A parent's later `update` does not: the row is on the server already.
   - The next read goes past the children held last round, so they cannot fill the window. Past 512 held in one round the cycle stops.
6. **Not yet:** the server row of a conflict is not kept (W16). An `update` resent after a lost answer conflicts with its own write
   until `processed_mutations` (W18; ADR-0046, _Amended — T3_ §8). No trigger calls the engine yet: wiring `appStarted`, the manual sync
   and `mutationCreated` is the W14 Flex.

## Consequences

- A form left open across a sync conflicts on save: the local `update … where version = ?` (ADR-0009) now sees the server's version.
  The form shows the existing conflict banner and the user saves again. Before the push, `version` never moved locally, so this could
  not happen.
- A held child is never dead-lettered for a parent that is merely slow. A parent that is refused for good holds its children for good
  too; they would be refused anyway, and Diagnostics shows the parent.
- One more read per batch (`entityIdsAwaitingCreate`, two small lookups on `sync_mutations`).

## Alternatives rejected

- **Stop the cycle at the first refusal.** It does not cover a parent waiting from an earlier cycle: the child is due now, the parent
  later, and the child goes alone.
- **Treat a foreign-key refusal as retryable.** The child would bounce off the server once per cycle until the parent landed, each
  bounce an attempt counted against it.
- **Delete the mutation and stamp the row in two steps.** A kill in between leaves a synced row with its old version, or a deleted
  mutation with a pending row.

## How it is validated

- `sync_engine_test.dart`, 15 tests on a real in-memory database and the real repositories, against `FakeSyncRemote`, a server as small
  as `push_mutations` (version per row, the version check, insert-if-absent, the foreign key). Parent and child in one batch; the row
  taking the server's stamps; a write in flight rebased and sent in the same cycle; `acknowledge` rebasing and leaving the row pending,
  settling only an in-flight mutation, and writing the DAO's `synced`; no answer; a bug propagating; a child held, then sent behind its
  parent; a child sent when only the parent's update waits; conflict and rejection; orphans reset once; one flight for two triggers;
  100 mutations in batches of 64 and 36.
- They bite: with every child let through, the held test fails; without the rebase, two fail; without `synced`, the first fails.

## Amended — W14 T5 (2026-12-06)

§4 is superseded by ADR-0048: a thrown push is classified as `retryable` (30 s), `unauthenticated` (due at once) or `refused` (30 min),
stored under its own code instead of `push_failed`, and never fails its batch. `GPSyncReport` carries the failure that stopped the cycle.

## Amended — W14 review (2026-12-06): a parent that cannot go no longer blocks the queue

**Bug.** §5 held a child in memory, after the read. When the first rows read were all children of a `create` that could not go — failed,
conflicted, or waiting out a delay — the batch came back empty and the cycle stopped before it read any further: a rejected account with
64 transactions stopped every later write of the device from ever being sent. The 512 cap never applied, since no second read happened.
A seeded category that conflicts, with its transactions behind it, is the realistic case.

**Decision.**

- `getReadyMutations` leaves out a transaction whose account, destination or category still has a queued `create` that is not pending and
  due. Such a child is not read at all, so it cannot fill a window; it goes once its parent does, and stays counted in
  `countUnsyncedEntities`. The lookup is one entity-index search per parent column (the query plan test pins it).
- What is left to hold is a child whose parent is due but further down the queue (the parent waited out a delay, its children did not).
  When every row read is such a child, the engine doubles the window and reads again, until the parent is in it or the read reached the end
  of the queue. `maxHeld` is gone.
- `GPSyncReport.held` now counts only those: children read but not sent in the last round. A child behind a parent that cannot go is no
  longer counted there.

**Cost.** 50k children of a failed parent at the head of the queue, 64 other mutations behind them: one ready read takes about 75 ms on
the host (in-memory database, three runs, 73–82 ms), walking the status index past every child.

**Validated.** Queue: a child left out for each parent column while its create is failed and back once it is gone; left out while the
create is conflicted, in flight or not due, returned beside a due one; not held by a parent's update. Engine: a rejected account with 65
transactions, and an unrelated account still applied; 128 due children ahead of a parent due after its retry, all 129 applied with the
parent leading. Without the filter, seven tests fail; stopping on an empty batch again, one fails.
