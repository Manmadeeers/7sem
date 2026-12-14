import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../data/presence_repository.dart';

part 'presence_event.dart';
part 'presence_state.dart';

class PresenceBloc extends Bloc<PresenceEvent, PresenceState> {
  PresenceBloc({
    required PresenceRepository repository,
    required String userId,
  }) : _repository = repository,
       _userId = userId,
       super(const PresenceInitial()) {
    on<PresenceStarted>(_onStarted);
    on<PresenceLifecycleChanged>(_onLifecycleChanged);
    on<_PresenceChanged>(
      (event, emit) => emit(PresenceLoadSuccess(event.presence)),
    );
    on<_PresenceFailed>(
      (event, emit) => emit(PresenceLoadFailure(event.message)),
    );
  }

  final PresenceRepository _repository;
  final String _userId;
  StreamSubscription<UserPresence>? _subscription;

  Future<void> _onStarted(
    PresenceStarted event,
    Emitter<PresenceState> emit,
  ) async {
    emit(const PresenceLoadInProgress());
    try {
      await _repository.start(_userId);
      await _subscription?.cancel();
      _subscription = _repository.watch(_userId).listen(
        (presence) => add(_PresenceChanged(presence)),
        onError: (Object error) => add(_PresenceFailed(error.toString())),
      );
    } catch (error) {
      emit(PresenceLoadFailure(error.toString()));
    }
  }

  Future<void> _onLifecycleChanged(
    PresenceLifecycleChanged event,
    Emitter<PresenceState> emit,
  ) => _repository.setForeground(event.foreground);

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    await _repository.stop();
    return super.close();
  }
}
