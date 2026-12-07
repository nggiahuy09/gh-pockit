part of 'sync_now_bloc.dart';

@immutable
sealed class SyncNowEvent {
  const SyncNowEvent();
}

final class SyncNowRequestEvent extends SyncNowEvent {
  const SyncNowRequestEvent();
}
