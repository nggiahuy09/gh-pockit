import 'dart:async';

import '../logging/app_logger.dart';
import 'sync_engine.dart';
import 'sync_queue_repository.dart';
import 'sync_reason.dart';

/// When the engine runs (ADR-0049). Registered only for a remote config, like the engine.
abstract interface class GPSyncScheduler {
  /// A cycle now, or, when one is running, one more right after it, shared by every request made meanwhile: the running cycle may have read
  /// the queue before the write that asked. Throws only on a local database error.
  Future<GPSyncReport> request(GPSyncReason reason);

  /// Completes once no cycle is running or waiting.
  Future<void> whenIdle();
}

final class GPEngineSyncScheduler implements GPSyncScheduler {
  GPEngineSyncScheduler({required GPSyncEngine engine, required GPSyncQueueRepository queue, required GPAppLogger logger}) : _engine = engine, _queue = queue, _logger = logger;

  final GPSyncEngine _engine;
  final GPSyncQueueRepository _queue;
  final GPAppLogger _logger;

  Future<GPSyncReport>? _running;
  Future<GPSyncReport>? _waiting;
  StreamSubscription<void>? _enqueued;

  /// Syncs after every committed write that queues a mutation. A burst of writes costs one running cycle and one waiting.
  void start() => _enqueued ??= _queue.watchEnqueued().listen((_) => trigger(GPSyncReason.mutationCreated));

  Future<void> dispose() async {
    await _enqueued?.cancel();
    _enqueued = null;
  }

  /// [request] for a caller that does not wait: a failure is logged, not thrown.
  void trigger(GPSyncReason reason) => unawaited(
    request(reason).then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) =>
          _logger.error('sync cycle failed', fields: {'reason': reason.name, 'error': error.runtimeType.toString()}, error: error, stackTrace: stackTrace),
    ),
  );

  @override
  Future<GPSyncReport> request(GPSyncReason reason) {
    final running = _running;
    if (running == null) return _run(reason);
    return _waiting ??= running.then<void>((_) {}, onError: (Object _) {}).then((_) {
      _waiting = null;
      return _run(reason);
    });
  }

  Future<GPSyncReport> _run(GPSyncReason reason) => _running = _engine.synchronize(reason).whenComplete(() => _running = null);

  @override
  Future<void> whenIdle() async {
    while (true) {
      final pending = _waiting ?? _running;
      if (pending == null) return;
      await pending.then<void>((_) {}, onError: (Object _) {});
    }
  }
}
