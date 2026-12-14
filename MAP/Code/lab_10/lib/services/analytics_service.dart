import 'package:firebase_analytics/firebase_analytics.dart';

abstract class AnalyticsService {
  Future<void> log(String name, [Map<String, Object>? parameters]);
}

class FirebaseAnalyticsService implements AnalyticsService {
  FirebaseAnalyticsService({FirebaseAnalytics? analytics})
    : _analytics = analytics ?? FirebaseAnalytics.instance;

  final FirebaseAnalytics _analytics;

  @override
  Future<void> log(String name, [Map<String, Object>? parameters]) {
    return _analytics.logEvent(name: name, parameters: parameters);
  }
}

class MemoryAnalyticsService implements AnalyticsService {
  final events = <String>[];

  @override
  Future<void> log(String name, [Map<String, Object>? parameters]) async {
    events.add(name);
  }
}
