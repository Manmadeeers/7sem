part of 'config_bloc.dart';

sealed class ConfigState extends Equatable {
  const ConfigState();

  @override
  List<Object?> get props => const [];
}

final class ConfigInitial extends ConfigState {
  const ConfigInitial();
}

final class ConfigLoadInProgress extends ConfigState {
  const ConfigLoadInProgress();
}

final class ConfigLoadSuccess extends ConfigState {
  const ConfigLoadSuccess(this.config);
  final AppConfig config;

  @override
  List<Object> get props => [config.likeEnabled, config.promoColorHex];
}

final class ConfigLoadFailure extends ConfigState {
  const ConfigLoadFailure({required this.message, required this.fallback});
  final String message;
  final AppConfig fallback;

  @override
  List<Object> get props => [message, fallback.likeEnabled, fallback.promoColorHex];
}
