import 'sync_entity_type.dart';
import 'sync_mutation.dart';
import 'sync_operation.dart';

/// One write for `GPSyncQueueRepository.enqueueAll`.
typedef GPSyncEnqueue = ({GPSyncEntityType entityType, String entityId, GPSyncOperation operation, Map<String, Object?> payload});

/// The outbox (ADR-0044). Every method throws rather than returning a `GPResult`: [enqueue] runs inside the entity write's transaction,
/// and a failure swallowed there would commit the entity without its mutation (golden rule 3).
abstract interface class GPSyncQueueRepository {
  /// Queues [operation] of the entity, folding it into that entity's unsent mutation when there is one. Call it inside the same
  /// `transaction()` as the entity write. [payload] is the row as written, with the server's column names.
  Future<GPSyncMutation> enqueue({required GPSyncEntityType entityType, required String entityId, required GPSyncOperation operation, required Map<String, Object?> payload});

  /// [enqueue] for many writes at once, in their order, in one batch for every entity with no unsent mutation; returns how many. For the
  /// claim and the backfill, which queue a whole database (ADR-0044).
  Future<int> enqueueAll(List<GPSyncEnqueue> writes);

  /// Pending and due, oldest first, and only each entity's oldest mutation left: a conflicted or failed one holds the entity's later ones
  /// until it is resolved. A transaction whose account or category `create` is queued but cannot go now (failed, conflicted, in flight,
  /// not due) is left out too. A row this build cannot read is marked failed and left out.
  Future<List<GPSyncMutation>> getReadyMutations({int limit});

  /// Counts the attempt and marks it in flight, before the request leaves. Send exactly what this returns: a write that folded into the
  /// mutation after [getReadyMutations] read it is in here, not in the earlier copy. Null when it is no longer pending, or an older
  /// mutation of the same entity is still queued.
  Future<GPSyncMutation?> markSending(String id);

  /// The server applied it: the mutation is deleted (golden rule 6).
  Future<void> complete(String id);

  /// [complete] for an answered push, in one transaction with what the answer changes locally (ADR-0009, ADR-0044): the entity's row takes
  /// [serverVersion], and, when nothing else of it is queued, [serverUpdatedAt] and `synced`. A later write still queued is rebased onto
  /// [serverVersion] instead. Only a mutation in flight is settled.
  Future<void> acknowledge(String id, {required int serverVersion, required DateTime serverUpdatedAt});

  /// Entities of [entityType] whose `create` is still queued, in any state: the server may not have the row yet.
  Future<Set<String>> entityIdsAwaitingCreate(GPSyncEntityType entityType);

  /// Back to pending, due at [nextAttemptAt]; the attempt was already counted by [markSending].
  Future<void> scheduleRetry(String id, {required DateTime nextAttemptAt, required String errorCode});

  Future<void> markConflict(String id, {required String errorCode});

  /// Non-retryable: kept for Diagnostics, never pushed again.
  Future<void> markFailed(String id, {required String errorCode});

  /// Mutations a kill left in flight go back to pending, their attempt still counted. Run once at launch, before any push.
  Future<int> resetOrphans();

  /// Entities with any mutation left, whatever its state: each one is a change the server may not have.
  Future<int> countUnsyncedEntities();

  /// Fires when a new mutation is queued. A fold into an unsent one and every write the push makes do not fire it, so a sync never triggers
  /// itself. It may fire before the enclosing transaction commits; a read it starts waits for that transaction (one connection), so it sees
  /// the row only once committed, and never after a rollback.
  Stream<void> watchEnqueued();
}
