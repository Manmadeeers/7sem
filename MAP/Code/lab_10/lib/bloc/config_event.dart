part of 'config_bloc.dart';

sealed class ConfigEvent extends Equatable {
  const ConfigEvent();

  @override
  List<Object?> get props => const [];
}

final class ConfigStarted extends ConfigEvent {
  const ConfigStarted();
}

final class ConfigRefreshRequested extends ConfigEvent {
  const ConfigRefreshRequested();
}

final class _ConfigChanged extends ConfigEvent {
  const _ConfigChanged(this.config);
  final AppConfig config;
}

final class _ConfigFailed extends ConfigEvent {
  const _ConfigFailed(this.message, this.fallback);
  final String message;
  final AppConfig fallback;
}
