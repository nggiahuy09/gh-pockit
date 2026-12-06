import 'package:flutter/foundation.dart';
import 'package:ghpockit/core/sync/sync_entity_type.dart';
import 'package:ghpockit/core/sync/sync_mutation.dart';
import 'package:ghpockit/core/sync/sync_operation.dart';
import 'package:ghpockit/core/sync/sync_push_result.dart';
import 'package:ghpockit/core/sync/sync_remote_data_source.dart';

import 'fake_clock.dart';

/// A server as small as `push_mutations` (ADR-0046): a version per row, the version check, insert-if-absent, a create that finds its row
/// never writing it, and a transaction refused on its foreign key when its account or category is missing. Stamps from [clock].
final class FakeSyncRemote implements GPSyncRemoteDataSource {
  FakeSyncRemote(this.clock);

  final FakeClock clock;

  /// The server's version of each row it holds.
  final Map<(GPSyncEntityType, String), int> versions = {};

  /// The columns of each row it holds, without the server's stamps.
  final Map<(GPSyncEntityType, String), Map<String, Object?>> rows = {};

  /// Every batch received, as sent.
  final List<List<GPSyncMutation>> batches = [];

  /// Thrown by the next push instead of answering, after the batch is recorded.
  Exception? failNext;

  /// Runs after a batch arrives and before it is answered: the app writing while a push is in flight.
  Future<void> Function()? whileInFlight;

  /// Answers this mutation instead of the rules above.
  final Map<String, GPSyncPushResult> answerFor = {};

  @override
  Future<List<GPSyncPushResult>> push(List<GPSyncMutation> mutations) async {
    batches.add(mutations);
    if (whileInFlight case final hook?) await hook();
    if (failNext case final failure?) {
      failNext = null;
      throw failure;
    }
    return [for (final mutation in mutations) answerFor[mutation.id] ?? _apply(mutation)];
  }

  GPSyncPushResult _apply(GPSyncMutation mutation) {
    final key = (mutation.entityType, mutation.entityId);
    final current = versions[key];
    if (mutation.operation == GPSyncOperation.create && current == null) {
      final missing = _missingParent(mutation);
      if (missing != null) return GPSyncPushRejected(mutationId: mutation.id, code: missing);
      return _stamp(mutation, key, 1);
    }
    if (current == null) return GPSyncPushRejected(mutationId: mutation.id, code: 'not_found');
    final conflict = GPSyncPushConflict(mutationId: mutation.id, remote: {'id': mutation.entityId, 'version': current});
    if (mutation.payload['version'] != current) return conflict;
    if (mutation.operation == GPSyncOperation.create) {
      // Never written over: applied only when the row is what this create carries.
      if (!mapEquals(rows[key], _columns(mutation))) return conflict;
      return GPSyncPushApplied(mutationId: mutation.id, serverVersion: current, serverUpdatedAt: stampedAt[key]!);
    }
    return _stamp(mutation, key, current + 1);
  }

  /// When each row was last stamped.
  final Map<(GPSyncEntityType, String), DateTime> stampedAt = {};

  static Map<String, Object?> _columns(GPSyncMutation mutation) =>
      {...mutation.payload}..removeWhere((column, _) => const {'version', 'updated_at', 'created_at', 'sync_status'}.contains(column));

  GPSyncPushApplied _stamp(GPSyncMutation mutation, (GPSyncEntityType, String) key, int version) {
    versions[key] = version;
    rows[key] = _columns(mutation);
    clock.advance(const Duration(milliseconds: 1));
    stampedAt[key] = clock.nowUtc();
    return GPSyncPushApplied(mutationId: mutation.id, serverVersion: version, serverUpdatedAt: clock.nowUtc());
  }

  String? _missingParent(GPSyncMutation mutation) {
    if (mutation.entityType != GPSyncEntityType.transaction) return null;
    for (final (column, type) in [('account_id', GPSyncEntityType.account), ('destination_account_id', GPSyncEntityType.account), ('category_id', GPSyncEntityType.category)]) {
      if (mutation.payload[column] case final String id when !versions.containsKey((type, id))) return 'transactions_${column}_owner_id_fkey';
    }
    return null;
  }
}
