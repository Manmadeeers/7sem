part of 'messaging_bloc.dart';

sealed class MessagingEvent extends Equatable {
  const MessagingEvent();

  @override
  List<Object?> get props => const [];
}

final class MessagingStarted extends MessagingEvent {
  const MessagingStarted();
}

final class _MessagingTokenChanged extends MessagingEvent {
  const _MessagingTokenChanged(this.token);
  final String token;
}

final class _MessageReceived extends MessagingEvent {
  const _MessageReceived(this.message);
  final String message;
}
