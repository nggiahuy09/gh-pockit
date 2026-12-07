part of 'sync_now_bloc.dart';

@immutable
sealed class SyncNowState with Equatable {
  const SyncNowState();

  @override
  List<Object?> get props => const [];
}

final class SyncNowIdleState extends SyncNowState {
  const SyncNowIdleState();
}

final class SyncNowRunningState extends SyncNowState {
  const SyncNowRunningState();
}

/// [needsAttention]: changes the server answered with a conflict or a refusal.
final class SyncNowDoneState extends SyncNowState {
  const SyncNowDoneState({required this.needsAttention});

  final int needsAttention;

  @override
  List<Object?> get props => [needsAttention];
}

final class SyncNowErrorState extends SyncNowState {
  const SyncNowErrorState(this.failure);

  final GPFailure failure;

  @override
  List<Object?> get props => [failure];
}
