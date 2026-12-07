import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meta/meta.dart';

import '../../../../app/di/injector.dart';
import '../../../../core/bloc/transformers.dart';
import '../../../../core/domain/use_case.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../../core/sync/sync_scheduler.dart';
import '../../domain/usecases/sync_now_use_case.dart';

part 'sync_now_event.dart';

part 'sync_now_state.dart';

final class SyncNowBloc extends Bloc<SyncNowEvent, SyncNowState> {
  SyncNowBloc() : super(const SyncNowIdleState()) {
    on<SyncNowEvent>(_eventHandler, transformer: sequential());
  }

  // Late: Settings builds the bloc on every visit, and a local-only build registers no scheduler and never shows the button.
  late final _syncNow = SyncNowUseCase(getIt.get<GPSyncScheduler>());

  Future<void> _eventHandler(SyncNowEvent event, Emitter<SyncNowState> emit) async {
    switch (event) {
      case SyncNowRequestEvent():
        await _requestHandler(emit);
    }
  }

  Future<void> _requestHandler(Emitter<SyncNowState> emit) async {
    if (state is SyncNowRunningState) return;

    emit(const SyncNowRunningState());
    emit(switch (await _syncNow.execute(const GPNoInput())) {
      GPOk(:final value) => SyncNowDoneState(needsAttention: value),
      GPErr(:final failure) => SyncNowErrorState(failure),
    });
  }
}
