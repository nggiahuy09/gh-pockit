import 'package:flutter_test/flutter_test.dart';
import 'package:ghpockit/app/di/injector.dart';
import 'package:ghpockit/core/error/failure.dart';
import 'package:ghpockit/core/sync/sync_engine.dart';
import 'package:ghpockit/core/sync/sync_reason.dart';
import 'package:ghpockit/core/sync/sync_scheduler.dart';
import 'package:ghpockit/features/auth/presentation/bloc/sync_now_bloc.dart';

import '../../../../helpers/fake_sync_scheduler.dart';

late FakeSyncScheduler _sync;

SyncNowBloc _bloc() {
  final bloc = SyncNowBloc();
  addTearDown(bloc.close);
  return bloc;
}

void main() {
  setUp(() => getIt.registerSingleton<GPSyncScheduler>(_sync = FakeSyncScheduler()));

  tearDown(getIt.reset);

  test('a tap runs a manual cycle, then reports it done', () async {
    final bloc = _bloc();
    final states = <SyncNowState>[];
    final subscription = bloc.stream.listen(states.add);
    addTearDown(subscription.cancel);

    bloc.add(const SyncNowRequestEvent());
    await pumpEventQueue();

    expect(states, const [SyncNowRunningState(), SyncNowDoneState(needsAttention: 0)]);
    expect(_sync.requests, [GPSyncReason.manualRefresh]);
  });

  test('changes the server would not take are counted for the message', () async {
    _sync.report = const GPSyncReport(applied: 2, conflicts: 1);
    final bloc = _bloc()..add(const SyncNowRequestEvent());
    await pumpEventQueue();

    expect(bloc.state, const SyncNowDoneState(needsAttention: 1));
  });

  test('a cycle that stopped early is an error carrying its failure', () async {
    _sync.report = const GPSyncReport(retried: 3, failure: GPAuthenticationFailure());
    final bloc = _bloc()..add(const SyncNowRequestEvent());
    await pumpEventQueue();

    expect(bloc.state, const SyncNowErrorState(GPAuthenticationFailure()));
  });

  test('the next tap after a result runs again', () async {
    final bloc = _bloc()..add(const SyncNowRequestEvent());
    await pumpEventQueue();
    bloc.add(const SyncNowRequestEvent());
    await pumpEventQueue();

    expect(_sync.requests, hasLength(2));
  });
}
