import 'package:drift/drift.dart';

import '../database/database.dart';
import '../logging/app_logger.dart';
import '../utils/clock.dart';
import '../utils/uuid_generator.dart';
import 'sync_entity_type.dart';
import 'sync_mutation.dart';
import 'sync_mutation_mapper.dart';
import 'sync_mutation_status.dart';
import 'sync_operation.dart';
import 'sync_queue_repository.dart';

final class GPDriftSyncQueueRepository implements GPSyncQueueRepository {
  GPDriftSyncQueueRepository({required GPAppDatabase database, required GPClock clock, required GPUuidGenerator uuidGenerator, required GPAppLogger logger})
    : _database = database,
      _clock = clock,
      _uuidGenerator = uuidGenerator,
      _logger = logger;

  final GPAppDatabase _database;
  final GPClock _clock;
  final GPUuidGenerator _uuidGenerator;
  final GPAppLogger _logger;

  /// Repeats the partial index's WHERE with literals, or SQLite cannot prove it applies and scans instead.
  static const unattemptedSql = "SELECT * FROM sync_mutations WHERE entity_type = ?1 AND entity_id = ?2 AND status = 'pending' AND attempt_count = 0";

  /// Only the oldest mutation left for each entity: a later one sent while an earlier one waits could be applied first, and the earlier
  /// then lands on top of it (ADR-0044). By rowid, the queue order, which a clock set back cannot reorder. Due first, then queue order: the
  /// status index already ends with the rowid, so this order needs no sort and the LIMIT stops early, even with a claimed 50k due at once.
  /// A transaction whose parent cannot go now is left out, or a parent refused for good would fill every window (ADR-0047, Amended).
  static const readySql =
      '''
SELECT * FROM sync_mutations m
WHERE m.status = 'pending' AND m.next_attempt_at <= ?1
  AND NOT EXISTS (SELECT 1 FROM sync_mutations e WHERE e.entity_type = m.entity_type AND e.entity_id = m.entity_id AND e.rowid < m.rowid $_holdsEntity)
  AND (m.entity_type <> 'transaction' OR NOT EXISTS ($_parentCannotGo))
ORDER BY m.next_attempt_at, m.rowid
LIMIT ?2''';

  /// A queued `create` of the transaction's account, destination or category that this read could not return: failed, conflicted, in
  /// flight, or not due. Sent alone, the child would be refused on the server's foreign key, and that refusal is final.
  static const _parentCannotGo = r'''
SELECT 1 FROM sync_mutations p
WHERE p.operation = 'create' AND NOT (p.status = 'pending' AND p.next_attempt_at <= ?1)
  AND ((p.entity_type = 'account' AND p.entity_id IN (json_extract(m.payload_json, '$.account_id'), json_extract(m.payload_json, '$.destination_account_id')))
    OR (p.entity_type = 'category' AND p.entity_id = json_extract(m.payload_json, '$.category_id')))''';

  /// Whether an older mutation of the same entity is still in the queue, in any state.
  static const olderOfEntitySql =
      '''
SELECT EXISTS (
  SELECT 1 FROM sync_mutations m JOIN sync_mutations e ON e.entity_type = m.entity_type AND e.entity_id = m.entity_id AND e.rowid < m.rowid $_holdsEntity
  WHERE m.id = ?1
) AS waiting''';

  /// An unreadable row can never be sent, so it does not hold its entity's later mutations; it stays, failed, for Diagnostics.
  static const _holdsEntity = "AND NOT (e.status = 'failed' AND e.last_error_code = '$unreadableRowCode')";

  static const countUnsyncedEntitiesSql = 'SELECT COUNT(*) AS entities FROM (SELECT DISTINCT entity_type, entity_id FROM sync_mutations)';

  /// Stored on a row this build cannot read, so Diagnostics can tell it from a failure the server reported.
  static const unreadableRowCode = 'unreadable_row';

  static const defaultReadyLimit = 50;

  /// `TransactionDao.syncedSyncStatus`, which core cannot import; a test pins the two together.
  static const syncedSyncStatus = 'synced';

  $SyncMutationsTableTable get _table => _database.syncMutationsTable;

  @override
  Future<GPSyncMutation> enqueue({required GPSyncEntityType entityType, required String entityId, required GPSyncOperation operation, required Map<String, Object?> payload}) {
    // Joins the caller's transaction as a savepoint, so the lookup and the write see the same queue.
    return _database.transaction(() async {
      final unsent = await _database
          .customSelect(unattemptedSql, variables: [Variable.withString(entityType.storageValue), Variable.withString(entityId)], readsFrom: {_table})
          .getSingleOrNull();

      if (unsent != null) {
        switch (_table.map(unsent.data).toDomain()) {
          case GPMappedSyncMutation(:final mutation):
            final folded = mutation.coalescedWith(operation: operation, payload: payload);
            await (_database.update(_table)..where((t) => t.id.equals(folded.id))).write(folded.toFoldPatch());
            return folded;
          case GPUnmappableSyncMutationRow(:final reason):
            // Nothing can fold into a row it cannot read; marking it failed moves it out of the partial index for the new one.
            await _markUnreadable(unsent.read<String>('id'), reason);
        }
      }

      final mutation = GPSyncMutation.enqueued(
        id: _uuidGenerator.v7(),
        entityType: entityType,
        entityId: entityId,
        operation: operation,
        payload: payload,
        idempotencyKey: _uuidGenerator.v4(),
        createdAt: _clock.nowUtc(),
      );
      await _database.into(_table).insert(mutation.toInsert());
      return mutation;
    });
  }

  @override
  Future<int> enqueueAll(List<GPSyncEnqueue> writes) {
    return _database.transaction(() async {
      // One read of which entities already hold an unsent mutation; those fold one by one, the rest go in one batch.
      final unsent = {
        for (final row in await _database.customSelect("SELECT entity_type, entity_id FROM sync_mutations WHERE status = 'pending' AND attempt_count = 0").get())
          (row.read<String>('entity_type'), row.read<String>('entity_id')),
      };
      final fresh = <GPSyncMutation>[];
      for (final write in writes) {
        if (unsent.contains((write.entityType.storageValue, write.entityId))) {
          await enqueue(entityType: write.entityType, entityId: write.entityId, operation: write.operation, payload: write.payload);
          continue;
        }
        fresh.add(
          GPSyncMutation.enqueued(
            id: _uuidGenerator.v7(),
            entityType: write.entityType,
            entityId: write.entityId,
            operation: write.operation,
            payload: write.payload,
            idempotencyKey: _uuidGenerator.v4(),
            createdAt: _clock.nowUtc(),
          ),
        );
      }
      await _database.batch((batch) => batch.insertAll(_table, [for (final mutation in fresh) mutation.toInsert()]));
      return writes.length;
    });
  }

  @override
  Future<List<GPSyncMutation>> getReadyMutations({int limit = defaultReadyLimit}) async {
    final rows = await _database
        .customSelect(readySql, variables: [Variable.withInt(_clock.nowEpochMillis()), Variable.withInt(limit)], readsFrom: {_table})
        .map((row) => _table.map(row.data))
        .get();

    final ready = <GPSyncMutation>[];
    for (final row in rows) {
      switch (row.toDomain()) {
        case GPMappedSyncMutation(:final mutation):
          ready.add(mutation);
        case GPUnmappableSyncMutationRow(:final reason):
          await _markUnreadable(row.id, reason);
      }
    }
    return ready;
  }

  @override
  Future<GPSyncMutation?> markSending(String id) {
    return _database.transaction(() async {
      final row = await (_database.select(_table)..where((t) => t.id.equals(id))).getSingleOrNull();
      if (row == null) return null;

      switch (row.toDomain()) {
        case GPUnmappableSyncMutationRow(:final reason):
          await _markUnreadable(id, reason);
          return null;
        case GPMappedSyncMutation(:final mutation):
          if (mutation.status != GPSyncMutationStatus.pending) return null;
          // A caller that skipped `getReadyMutations` still cannot send out of the entity's order.
          final waiting = await _database.customSelect(olderOfEntitySql, variables: [Variable.withString(id)], readsFrom: {_table}).getSingle();
          if (waiting.read<bool>('waiting')) return null;
          final sent = mutation.sending();
          await (_database.update(_table)..where((t) => t.id.equals(id))).write(sent.toStatePatch());
          return sent;
      }
    });
  }

  @override
  Future<void> complete(String id) => (_database.delete(_table)..where((t) => t.id.equals(id))).go();

  @override
  Future<void> acknowledge(String id, {required int serverVersion, required DateTime serverUpdatedAt}) {
    return _database.transaction(() async {
      final row = await (_database.select(_table)..where((t) => t.id.equals(id) & t.status.equals(GPSyncMutationStatus.processing.storageValue))).getSingleOrNull();
      if (row == null) return;

      await (_database.delete(_table)..where((t) => t.id.equals(id))).go();
      final entityType = GPSyncEntityType.fromStorage(row.entityType);
      // A row this build reads was marked failed before it could be sent, so a sent one always maps.
      if (entityType == null) return;

      // At most one: only the entity's oldest mutation is ever sent, and it stays unattempted until this one leaves (ADR-0044).
      final later = await _database
          .customSelect(unattemptedSql, variables: [Variable.withString(row.entityType), Variable.withString(row.entityId)], readsFrom: {_table})
          .getSingleOrNull();
      if (later != null) {
        switch (_table.map(later.data).toDomain()) {
          case GPMappedSyncMutation(:final mutation):
            await (_database.update(_table)..where((t) => t.id.equals(mutation.id))).write(mutation.rebasedOn(serverVersion).toFoldPatch());
          case GPUnmappableSyncMutationRow(:final reason):
            await _markUnreadable(later.read<String>('id'), reason);
        }
      }

      // The row keeps its own updated_at while a later local write waits: that write is newer than the stamp answering this one.
      final settled = later == null;
      final stampedAt = serverUpdatedAt.millisecondsSinceEpoch;
      switch (entityType) {
        case GPSyncEntityType.account:
          await (_database.update(_database.accountsTable)..where((t) => t.id.equals(row.entityId))).write(
            AccountsTableCompanion(version: Value(serverVersion), updatedAt: settled ? Value(stampedAt) : const Value.absent()),
          );
        case GPSyncEntityType.category:
          await (_database.update(_database.categoriesTable)..where((t) => t.id.equals(row.entityId))).write(
            CategoriesTableCompanion(version: Value(serverVersion), updatedAt: settled ? Value(stampedAt) : const Value.absent()),
          );
        case GPSyncEntityType.transaction:
          await (_database.update(_database.transactionsTable)..where((t) => t.id.equals(row.entityId))).write(
            TransactionsTableCompanion(
              version: Value(serverVersion),
              updatedAt: settled ? Value(stampedAt) : const Value.absent(),
              syncStatus: settled ? const Value(syncedSyncStatus) : const Value.absent(),
            ),
          );
      }
    });
  }

  @override
  Future<Set<String>> entityIdsAwaitingCreate(GPSyncEntityType entityType) async {
    final rows =
        await (_database.selectOnly(_table, distinct: true)
              ..addColumns([_table.entityId])
              ..where(_table.entityType.equals(entityType.storageValue) & _table.operation.equals(GPSyncOperation.create.storageValue)))
            .get();
    return {for (final row in rows) row.read(_table.entityId)!};
  }

  @override
  Future<void> scheduleRetry(String id, {required DateTime nextAttemptAt, required String errorCode}) => _settleInFlight(
    id,
    SyncMutationsTableCompanion(
      status: Value(GPSyncMutationStatus.pending.storageValue),
      nextAttemptAt: Value(nextAttemptAt.millisecondsSinceEpoch),
      lastErrorCode: Value(errorCode),
    ),
  );

  @override
  Future<void> markConflict(String id, {required String errorCode}) =>
      _settleInFlight(id, SyncMutationsTableCompanion(status: Value(GPSyncMutationStatus.conflict.storageValue), lastErrorCode: Value(errorCode)));

  @override
  Future<void> markFailed(String id, {required String errorCode}) =>
      _settleInFlight(id, SyncMutationsTableCompanion(status: Value(GPSyncMutationStatus.failed.storageValue), lastErrorCode: Value(errorCode)));

  @override
  Future<int> resetOrphans() async {
    final reset = await (_database.update(_table)..where((t) => t.status.equals(GPSyncMutationStatus.processing.storageValue))).write(
      SyncMutationsTableCompanion(status: Value(GPSyncMutationStatus.pending.storageValue)),
    );
    if (reset > 0) _logger.info('orphaned sync mutations reset to pending', fields: {'count': reset});
    return reset;
  }

  @override
  Future<int> countUnsyncedEntities() async {
    final row = await _database.customSelect(countUnsyncedEntitiesSql, readsFrom: {_table}).getSingle();
    return row.read<int>('entities');
  }

  @override
  Stream<void> watchEnqueued() => _database.tableUpdates(TableUpdateQuery.onTable(_table, limitUpdateKind: UpdateKind.insert)).map((_) {});

  /// Only a mutation in flight has an answer to settle; any other is left alone.
  Future<void> _settleInFlight(String id, SyncMutationsTableCompanion patch) =>
      (_database.update(_table)..where((t) => t.id.equals(id) & t.status.equals(GPSyncMutationStatus.processing.storageValue))).write(patch);

  Future<void> _markUnreadable(String id, GPSyncMutationMapperReason reason) async {
    await (_database.update(_table)..where((t) => t.id.equals(id))).write(
      SyncMutationsTableCompanion(status: Value(GPSyncMutationStatus.failed.storageValue), lastErrorCode: const Value(unreadableRowCode)),
    );
    _logger.warn('unreadable sync mutation marked failed', fields: {'mutation_id': id, 'reason': reason.name});
  }
}
