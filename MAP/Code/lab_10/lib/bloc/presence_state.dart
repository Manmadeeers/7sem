part of 'presence_bloc.dart';

sealed class PresenceState extends Equatable {
  const PresenceState();

  @override
  List<Object?> get props => const [];
}

final class PresenceInitial extends PresenceState {
  const PresenceInitial();
}

final class PresenceLoadInProgress extends PresenceState {
  const PresenceLoadInProgress();
}

final class PresenceLoadSuccess extends PresenceState {
  const PresenceLoadSuccess(this.presence);
  final UserPresence presence;

  @override
  List<Object?> get props => [presence.value, presence.lastChanged];
}

final class PresenceLoadFailure extends PresenceState {
  const PresenceLoadFailure(this.message);
  final String message;

  @override
  List<Object> get props => [message];
}
