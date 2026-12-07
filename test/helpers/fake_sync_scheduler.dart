import 'dart:async';

import 'package:ghpockit/core/sync/sync_engine.dart';
import 'package:ghpockit/core/sync/sync_reason.dart';
import 'package:ghpockit/core/sync/sync_scheduler.dart';

final class FakeSyncScheduler implements GPSyncScheduler {
  final List<GPSyncReason> requests = [];

  GPSyncReport report = const GPSyncReport();

  /// Thrown by the next request instead of answering.
  Exception? error;

  /// While set and not completed, [whenIdle] waits on it: a cycle still running.
  Completer<void>? running;

  int idleWaits = 0;

  @override
  Future<GPSyncReport> request(GPSyncReason reason) async {
    requests.add(reason);
    if (error case final failure?) throw failure;
    return report;
  }

  @override
  Future<void> whenIdle() async {
    idleWaits++;
    await running?.future;
  }
}
