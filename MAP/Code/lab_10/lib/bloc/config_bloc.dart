import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../data/config_repository.dart';

part 'config_event.dart';
part 'config_state.dart';

class ConfigBloc extends Bloc<ConfigEvent, ConfigState> {
  ConfigBloc({required ConfigRepository repository})
    : _repository = repository,
      super(const ConfigInitial()) {
    on<ConfigStarted>(_onStarted);
    on<ConfigRefreshRequested>(_onRefresh);
    on<_ConfigChanged>((event, emit) => emit(ConfigLoadSuccess(event.config)));
    on<_ConfigFailed>(
      (event, emit) => emit(
        ConfigLoadFailure(message: event.message, fallback: event.fallback),
      ),
    );
  }

  final ConfigRepository _repository;
  StreamSubscription<AppConfig>? _subscription;

  Future<void> _onStarted(
    ConfigStarted event,
    Emitter<ConfigState> emit,
  ) async {
    emit(const ConfigLoadInProgress());
    await _load(emit);
    await _subscription?.cancel();
    _subscription = _repository.updates().listen(
      (config) => add(_ConfigChanged(config)),
      onError: (Object error) => add(
        _ConfigFailed(error.toString(), currentConfig),
      ),
    );
  }

  Future<void> _onRefresh(
    ConfigRefreshRequested event,
    Emitter<ConfigState> emit,
  ) => _load(emit);

  Future<void> _load(Emitter<ConfigState> emit) async {
    try {
      emit(ConfigLoadSuccess(await _repository.load()));
    } catch (error) {
      emit(
        ConfigLoadFailure(
          message: error.toString(),
          fallback: currentConfig,
        ),
      );
    }
  }

  AppConfig get currentConfig => switch (state) {
    ConfigLoadSuccess(:final config) => config,
    ConfigLoadFailure(:final fallback) => fallback,
    _ => AppConfig.defaults,
  };

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
