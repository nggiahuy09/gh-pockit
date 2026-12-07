import '../../../../core/domain/use_case.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../../core/sync/sync_engine.dart';
import '../../../../core/sync/sync_reason.dart';
import '../../../../core/sync/sync_scheduler.dart';

/// Pushes now (ADR-0049). Answers how many changes the server would not take — a conflict or a refusal — which need a look; a cycle that
/// stopped early is its failure.
final class SyncNowUseCase with GPUseCase<GPNoInput, int> {
  const SyncNowUseCase(this._scheduler);

  final GPSyncScheduler _scheduler;

  @override
  Future<GPResult<int>> execute(GPNoInput input) async {
    final GPSyncReport report;
    try {
      report = await _scheduler.request(GPSyncReason.manualRefresh);
    } on Exception {
      // The scheduler throws only on a local database error.
      return const GPErr(GPDatabaseFailure());
    }
    if (report.failure case final failure?) return GPErr(failure);
    return GPOk(report.conflicts + report.rejected);
  }
}
