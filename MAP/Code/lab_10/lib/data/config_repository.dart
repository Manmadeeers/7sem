import 'package:firebase_remote_config/firebase_remote_config.dart';

class AppConfig {
  const AppConfig({
    required this.likeEnabled,
    required this.promoColorHex,
  });

  static const defaults = AppConfig(
    likeEnabled: true,
    promoColorHex: '#0F1626',
  );

  final bool likeEnabled;
  final String promoColorHex;
}

abstract class ConfigRepository {
  Future<AppConfig> load();
  Stream<AppConfig> updates();
}

class FirebaseConfigRepository implements ConfigRepository {
  FirebaseConfigRepository({FirebaseRemoteConfig? remoteConfig})
    : _remoteConfig = remoteConfig ?? FirebaseRemoteConfig.instance;

  final FirebaseRemoteConfig _remoteConfig;
  bool _configured = false;

  Future<void> _configure() async {
    if (_configured) return;
    await _remoteConfig.setDefaults(const {
      'like_enabled': true,
      'promo_block_color': '#0F1626',
    });
    await _remoteConfig.setConfigSettings(
      RemoteConfigSettings(
        fetchTimeout: const Duration(minutes: 1),
        minimumFetchInterval: const Duration(minutes: 5),
      ),
    );
    _configured = true;
  }

  AppConfig _current() => AppConfig(
    likeEnabled: _remoteConfig.getBool('like_enabled'),
    promoColorHex: _remoteConfig.getString('promo_block_color'),
  );

  @override
  Future<AppConfig> load() async {
    await _configure();
    await _remoteConfig.fetchAndActivate();
    return _current();
  }

  @override
  Stream<AppConfig> updates() async* {
    await _configure();
    await for (final _ in _remoteConfig.onConfigUpdated) {
      await _remoteConfig.activate();
      yield _current();
    }
  }
}

class MemoryConfigRepository implements ConfigRepository {
  const MemoryConfigRepository({this.config = AppConfig.defaults});

  final AppConfig config;

  @override
  Future<AppConfig> load() async => config;

  @override
  Stream<AppConfig> updates() => const Stream.empty();
}
