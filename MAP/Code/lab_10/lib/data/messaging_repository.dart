import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class MessagingInfo {
  const MessagingInfo({required this.token, this.lastMessage});

  final String? token;
  final String? lastMessage;
}

abstract class MessagingRepository {
  Future<String?> initialize();
  Stream<String> messages();
  Stream<String> tokenChanges();
}

class FirebaseMessagingRepository implements MessagingRepository {
  FirebaseMessagingRepository({
    FirebaseMessaging? messaging,
    FlutterLocalNotificationsPlugin? notifications,
  }) : _messaging = messaging ?? FirebaseMessaging.instance,
       _notifications = notifications ?? FlutterLocalNotificationsPlugin();

  static const _channel = AndroidNotificationChannel(
    'shoe_shop_high_importance',
    'Shoe Shop notifications',
    description: 'Promotions and order updates.',
    importance: Importance.high,
  );

  final FirebaseMessaging _messaging;
  final FlutterLocalNotificationsPlugin _notifications;
  final _messages = StreamController<String>.broadcast();
  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  StreamSubscription<RemoteMessage>? _openedSubscription;

  @override
  Future<String?> initialize() async {
    await _messaging.requestPermission(alert: true, badge: true, sound: true);

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      await _notifications.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
      );
      final android = _notifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await android?.createNotificationChannel(_channel);
      await android?.requestNotificationsPermission();
    }

    await _foregroundSubscription?.cancel();
    _foregroundSubscription = FirebaseMessaging.onMessage.listen((message) {
      final title = message.notification?.title ?? 'Shoe Shop';
      final body = message.notification?.body ?? 'New message received';
      _messages.add('$title: $body');
      _notifications.show(
        id: message.hashCode,
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'shoe_shop_high_importance',
            'Shoe Shop notifications',
            channelDescription: 'Promotions and order updates.',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
      );
    });

    await _openedSubscription?.cancel();
    _openedSubscription = FirebaseMessaging.onMessageOpenedApp.listen((
      message,
    ) {
      final title = message.notification?.title ?? 'Notification opened';
      _messages.add(title);
    });

    final registration = _messaging.onRegistered.first;
    await _messaging.register();
    try {
      return await registration.timeout(const Duration(seconds: 10));
    } on TimeoutException {
      // Some Android/Google Play Services combinations complete FCM
      // registration without replaying onRegistered to a late Dart listener.
      // The token API remains a useful compatibility fallback and is also
      // accepted by Firebase Console's "Send test message" dialog.
      // ignore: deprecated_member_use
      return _messaging.getToken();
    }
  }

  @override
  Stream<String> messages() => _messages.stream;

  @override
  Stream<String> tokenChanges() {
    // Keep the copied value usable as a classic FCM test target when it rotates.
    // ignore: deprecated_member_use
    return _messaging.onTokenRefresh;
  }
}

class MemoryMessagingRepository implements MessagingRepository {
  const MemoryMessagingRepository();

  @override
  Future<String?> initialize() async => 'test-fcm-token';

  @override
  Stream<String> messages() => const Stream.empty();

  @override
  Stream<String> tokenChanges() => const Stream.empty();
}
