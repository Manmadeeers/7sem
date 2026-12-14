part of 'messaging_bloc.dart';

sealed class MessagingState extends Equatable {
  const MessagingState();

  @override
  List<Object?> get props => const [];
}

final class MessagingInitial extends MessagingState {
  const MessagingInitial();
}

final class MessagingLoadInProgress extends MessagingState {
  const MessagingLoadInProgress();
}

final class MessagingLoadSuccess extends MessagingState {
  const MessagingLoadSuccess({required this.token, this.lastMessage});
  final String? token;
  final String? lastMessage;

  @override
  List<Object?> get props => [token, lastMessage];
}

final class MessagingLoadFailure extends MessagingState {
  const MessagingLoadFailure(this.message);
  final String message;

  @override
  List<Object> get props => [message];
}
