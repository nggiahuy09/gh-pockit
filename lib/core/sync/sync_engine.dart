import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

import '../error/failure.dart';
import '../logging/app_logger.dart';
import '../utils/clock.dart';
import 'sync_entity_type.dart';
import 'sync_mutation.dart';
import 'sync_push_error.dart';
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
    this.refusedDelay = const Duration(minutes: 30),
  }) : _queue = queue,
       _remote = remote,
       _clock = clock,
       _logger = logger;

  final GPSyncQueueRepository _queue;
  final GPSyncRemoteDataSource _remote;
  final GPClock _clock;
  final GPAppLogger _logger;

  /// After a [GPSyncPushErrorKind.retryable] error. Flat until the backoff (W19).
  final Duration retryDelay;

  /// After a [GPSyncPushErrorKind.refused] one: resending soon would meet the same refusal.
  final Duration refusedDelay;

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
    var window = maxPushBatchSize;
    while (true) {
      final ready = await _queue.getReadyMutations(limit: window);
      final (batch, held) = await _takeBatch(ready);
      report.held = held;
      if (batch.isEmpty) {
        // Every row read is a child whose parent's create is due further down: the queue returns no child whose parent cannot go. Read
        // deeper, doubling so a long run of them costs a few reads, unless this one already reached the end.
        if (held == 0 || ready.length < window) break;
        window *= 2;
        continue;
      }
      // Read past the children held this round, or they would fill the next window.
      window = maxPushBatchSize + held;

      final List<GPSyncPushResult> results;
      try {
        results = await _remote.push(batch);
      } on Exception catch (error) {
        // No answer: any of them may have landed, so none is failed, each keeps its key and goes round again, and the cycle stops, as the
        // next batch would meet the same fault (ADR-0048). An Error is a bug and propagates; its batch stays in flight until the next launch.
        final pushError = classifyPushError(error);
        final now = _clock.nowUtc();
        final nextAttemptAt = switch (pushError.kind) {
          GPSyncPushErrorKind.retryable => now.add(retryDelay),
          GPSyncPushErrorKind.unauthenticated => now,
          GPSyncPushErrorKind.refused => now.add(refusedDelay),
        };
        for (final mutation in batch) {
          await _queue.scheduleRetry(mutation.id, nextAttemptAt: nextAttemptAt, errorCode: pushError.code);
        }
        report
          ..retried += batch.length
          ..failure = pushError.failure;
        _logger.warn('sync push got no answer', fields: {'reason': reason.name, 'batch': batch.length, 'code': pushError.code, 'error': pushErrorLogCode(error)});
        break;
      }

      for (final result in results) {
        await _settle(result);
        report.count(result);
      }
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

  static const versionConflictCode = 'version_conflict';
}

/// What one cycle did. Counts only (golden rule 9).
@immutable
final class GPSyncReport with Equatable {
  const GPSyncReport({this.applied = 0, this.conflicts = 0, this.rejected = 0, this.retried = 0, this.held = 0, this.failure});

  final int applied;
  final int conflicts;
  final int rejected;

  /// Sent without an answer, due again later.
  final int retried;

  /// Read but not sent in the last round: the batch filled before its parent's `create` went. A child whose parent cannot go is not read.
  final int held;

  /// Why the cycle stopped early; null when it ran out of mutations to send.
  final GPFailure? failure;

  Map<String, Object?> toLog() => {'applied': applied, 'conflicts': conflicts, 'rejected': rejected, 'retried': retried, 'held': held, 'failure': failure?.runtimeType.toString()};

  @override
  List<Object?> get props => [applied, conflicts, rejected, retried, held, failure];
}

final class _ReportBuilder {
  int applied = 0;
  int conflicts = 0;
  int rejected = 0;
  int retried = 0;
  int held = 0;
  GPFailure? failure;

  void count(GPSyncPushResult result) => switch (result) {
    GPSyncPushApplied() => applied++,
    GPSyncPushConflict() => conflicts++,
    GPSyncPushRejected() => rejected++,
  };

  GPSyncReport build() => GPSyncReport(applied: applied, conflicts: conflicts, rejected: rejected, retried: retried, held: held, failure: failure);
}
