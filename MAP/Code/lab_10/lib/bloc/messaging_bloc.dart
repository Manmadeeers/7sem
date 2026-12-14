import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../data/messaging_repository.dart';
import '../services/analytics_service.dart';

part 'messaging_event.dart';
part 'messaging_state.dart';

class MessagingBloc extends Bloc<MessagingEvent, MessagingState> {
  MessagingBloc({
    required MessagingRepository repository,
    required AnalyticsService analytics,
  }) : _repository = repository,
       _analytics = analytics,
       super(const MessagingInitial()) {
    on<MessagingStarted>(_onStarted);
    on<_MessagingTokenChanged>(_onTokenChanged);
    on<_MessageReceived>(_onMessageReceived);
  }

  final MessagingRepository _repository;
  final AnalyticsService _analytics;
  StreamSubscription<String>? _messageSubscription;
  StreamSubscription<String>? _tokenSubscription;

  Future<void> _onStarted(
    MessagingStarted event,
    Emitter<MessagingState> emit,
  ) async {
    emit(const MessagingLoadInProgress());
    try {
      final token = await _repository.initialize();
      emit(MessagingLoadSuccess(token: token));
      _messageSubscription = _repository.messages().listen(
        (message) => add(_MessageReceived(message)),
      );
      _tokenSubscription = _repository.tokenChanges().listen(
        (token) => add(_MessagingTokenChanged(token)),
      );
    } catch (error) {
      emit(MessagingLoadFailure(error.toString()));
    }
  }

  void _onTokenChanged(
    _MessagingTokenChanged event,
    Emitter<MessagingState> emit,
  ) {
    final previous = state;
    emit(
      MessagingLoadSuccess(
        token: event.token,
        lastMessage: previous is MessagingLoadSuccess
            ? previous.lastMessage
            : null,
      ),
    );
  }

  Future<void> _onMessageReceived(
    _MessageReceived event,
    Emitter<MessagingState> emit,
  ) async {
    final previous = state;
    emit(
      MessagingLoadSuccess(
        token: previous is MessagingLoadSuccess ? previous.token : null,
        lastMessage: event.message,
      ),
    );
    await _analytics.log('notification_received');
  }

  @override
  Future<void> close() async {
    await _messageSubscription?.cancel();
    await _tokenSubscription?.cancel();
    return super.close();
  }
}
