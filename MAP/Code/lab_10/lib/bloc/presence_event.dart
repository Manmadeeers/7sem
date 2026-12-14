part of 'presence_bloc.dart';

sealed class PresenceEvent extends Equatable {
  const PresenceEvent();

  @override
  List<Object?> get props => const [];
}

final class PresenceStarted extends PresenceEvent {
  const PresenceStarted();
}

final class PresenceLifecycleChanged extends PresenceEvent {
  const PresenceLifecycleChanged(this.foreground);
  final bool foreground;

  @override
  List<Object> get props => [foreground];
}

final class _PresenceChanged extends PresenceEvent {
  const _PresenceChanged(this.presence);
  final UserPresence presence;
}

final class _PresenceFailed extends PresenceEvent {
  const _PresenceFailed(this.message);
  final String message;
}
