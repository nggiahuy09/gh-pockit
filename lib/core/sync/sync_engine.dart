import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

import '../logging/app_logger.dart';
import '../utils/clock.dart';
import 'sync_entity_type.dart';
import 'sync_mutation.dart';
import 'sync_push_result.dart';
import 'sync_push_wire.dart';
import 'sync_queue_repository.dart';
import 'sync_reason.dart';
import 'sync_remote_data_source.dart';

/// The sync cycle, push only for now (ADR-0047): batches from the queue until it has nothing left to send, each answer settled on its
/// own mutation. Pull joins at W15.
final class GPSyncEngine {
  GPSyncEngine({
    required GPSyncQueueRepository queue,
    required GPSyncRemoteDataSource remote,
    required GPClock clock,
    required GPAppLogger logger,
    this.retryDelay = const Duration(seconds: 30),
  }) : _queue = queue,
       _remote = remote,
       _clock = clock,
       _logger = logger;

  final GPSyncQueueRepository _queue;
  final GPSyncRemoteDataSource _remote;
  final GPClock _clock;
  final GPAppLogger _logger;

  /// One flat delay after a batch that got no answer. The policy (backoff, jitter, which errors retry) is T5 and W19.
  final Duration retryDelay;

  /// Past this many children held back in one round, the cycle stops rather than read ever deeper into a queue it cannot send yet.
  static const maxHeld = 512;

  Future<GPSyncReport>? _inFlight;
  bool _orphansReset = false;

  /// A second call while one runs gets the running one's future (CLAUDE.md §7). Throws only on a local database error.
  Future<GPSyncReport> synchronize(GPSyncReason reason) => _inFlight ??= _run(reason).whenComplete(() => _inFlight = null);

  Future<GPSyncReport> _run(GPSyncReason reason) async {
    if (!_orphansReset) {
      // Once per process, before the first push: whatever is `processing` now was orphaned by a kill.
      await _queue.resetOrphans();
      _orphansReset = true;
    }

    final report = _ReportBuilder();
    var heldLastRound = 0;
    while (true) {
      // Read past the children held last round, or they would fill the window and nothing else could go.
      final ready = await _queue.getReadyMutations(limit: maxPushBatchSize + heldLastRound);
      final (batch, held) = await _takeBatch(ready);
      report.held = heldLastRound = held;
      if (batch.isEmpty) break;

      final List<GPSyncPushResult> results;
      try {
        results = await _remote.push(batch);
      } on Exception catch (error) {
        // No answer: any of them may have landed, so each keeps its key and goes round again, and the cycle stops, as the next batch
        // would likely meet the same fault. An Error is a bug and propagates; its batch stays in flight until the next launch resets it.
        final nextAttemptAt = _clock.nowUtc().add(retryDelay);
        for (final mutation in batch) {
          await _queue.scheduleRetry(mutation.id, nextAttemptAt: nextAttemptAt, errorCode: pushFailedCode);
        }
        report.retried += batch.length;
        _logger.warn('sync push got no answer', fields: {'reason': reason.name, 'batch': batch.length, 'error': error.runtimeType.toString()});
        break;
      }

      for (final result in results) {
        await _settle(result);
        report.count(result);
      }
      if (held >= maxHeld) break;
    }

    final done = report.build();
    _logger.info('sync finished', fields: {'reason': reason.name, ...done.toLog()});
    return done;
  }

  /// Marks up to [maxPushBatchSize] mutations in flight, in queue order, and counts those held back. A transaction whose account or
  /// category still waits on its own `create` goes after that `create` in the batch, or not at all: sent alone, the server would refuse it
  /// on the foreign key, and that refusal is final.
  Future<(List<GPSyncMutation>, int)> _takeBatch(List<GPSyncMutation> ready) async {
    final awaitingCreate = {
      GPSyncEntityType.account: await _queue.entityIdsAwaitingCreate(GPSyncEntityType.account),
      GPSyncEntityType.category: await _queue.entityIdsAwaitingCreate(GPSyncEntityType.category),
    };
    final batch = <GPSyncMutation>[];
    final inBatch = <(GPSyncEntityType, String)>{};
    bool parentsSent(GPSyncMutation mutation) => _parentsOf(mutation).every((parent) => !awaitingCreate[parent.$1]!.contains(parent.$2) || inBatch.contains(parent));

    Future<void> send(GPSyncMutation mutation) async {
      final sending = await _queue.markSending(mutation.id);
      if (sending == null) return;
      batch.add(sending);
      inBatch.add((sending.entityType, sending.entityId));
    }

    // A child due before its parent (the parent waited out a delay) is deferred, then sent behind the parent if the parent made the batch.
    final deferred = <GPSyncMutation>[];
    for (final mutation in ready) {
      if (batch.length == maxPushBatchSize) break;
      if (parentsSent(mutation)) {
        await send(mutation);
      } else {
        deferred.add(mutation);
      }
    }
    var held = 0;
    for (final mutation in deferred) {
      if (batch.length < maxPushBatchSize && parentsSent(mutation)) {
        await send(mutation);
      } else {
        held++;
      }
    }
    return (batch, held);
  }

  static Iterable<(GPSyncEntityType, String)> _parentsOf(GPSyncMutation mutation) sync* {
    if (mutation.entityType != GPSyncEntityType.transaction) return;
    for (final column in ['account_id', 'destination_account_id']) {
      if (mutation.payload[column] case final String id) yield (GPSyncEntityType.account, id);
    }
    if (mutation.payload['category_id'] case final String id) yield (GPSyncEntityType.category, id);
  }

  Future<void> _settle(GPSyncPushResult result) async {
    switch (result) {
      case GPSyncPushApplied(:final mutationId, :final serverVersion, :final serverUpdatedAt):
        await _queue.acknowledge(mutationId, serverVersion: serverVersion, serverUpdatedAt: serverUpdatedAt);
      case GPSyncPushConflict(:final mutationId):
        await _queue.markConflict(mutationId, errorCode: versionConflictCode);
        _logger.warn('sync push conflict', fields: result.toLog());
      case GPSyncPushRejected(:final mutationId, :final code):
        await _queue.markFailed(mutationId, errorCode: code);
        _logger.warn('sync push rejected', fields: result.toLog());
    }
  }

  static const pushFailedCode = 'push_failed';
  static const versionConflictCode = 'version_conflict';
}

/// What one cycle did. Counts only (golden rule 9).
@immutable
final class GPSyncReport with Equatable {
  const GPSyncReport({this.applied = 0, this.conflicts = 0, this.rejected = 0, this.retried = 0, this.held = 0});

  final int applied;
  final int conflicts;
  final int rejected;

  /// Sent without an answer, due again after the retry delay.
  final int retried;

  /// Not sent: a parent's `create` was still queued.
  final int held;

  Map<String, Object?> toLog() => {'applied': applied, 'conflicts': conflicts, 'rejected': rejected, 'retried': retried, 'held': held};

  @override
  List<Object?> get props => [applied, conflicts, rejected, retried, held];
}

final class _ReportBuilder {
  int applied = 0;
  int conflicts = 0;
  int rejected = 0;
  int retried = 0;
  int held = 0;

  void count(GPSyncPushResult result) => switch (result) {
    GPSyncPushApplied() => applied++,
    GPSyncPushConflict() => conflicts++,
    GPSyncPushRejected() => rejected++,
  };

  GPSyncReport build() => GPSyncReport(applied: applied, conflicts: conflicts, rejected: rejected, retried: retried, held: held);
}
