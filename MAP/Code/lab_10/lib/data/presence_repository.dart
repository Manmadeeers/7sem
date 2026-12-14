import 'dart:async';

import 'package:firebase_database/firebase_database.dart';

enum PresenceValue { online, offline }

class UserPresence {
  const UserPresence({required this.value, this.lastChanged});

  final PresenceValue value;
  final DateTime? lastChanged;
}

abstract class PresenceRepository {
  Stream<UserPresence> watch(String userId);
  Future<void> start(String userId);
  Future<void> setForeground(bool foreground);
  Future<void> stop();
}

class FirebasePresenceRepository implements PresenceRepository {
  FirebasePresenceRepository({FirebaseDatabase? database})
    : _database = database ?? FirebaseDatabase.instance;

  final FirebaseDatabase _database;
  StreamSubscription<DatabaseEvent>? _connectionSubscription;
  DatabaseReference? _presenceReference;

  Map<String, Object> get _online => {
    'state': 'online',
    'lastChanged': ServerValue.timestamp,
  };

  Map<String, Object> get _offline => {
    'state': 'offline',
    'lastChanged': ServerValue.timestamp,
  };

  Future<void> _markOnline() async {
    final reference = _presenceReference;
    if (reference == null) return;
    await reference.onDisconnect().set(_offline);
    await reference.set(_online);
  }

  @override
  Future<void> start(String userId) async {
    await stop();
    _presenceReference = _database.ref('presence/$userId');
    _connectionSubscription = _database
        .ref('.info/connected')
        .onValue
        .listen((event) {
          final connected = event.snapshot.value as bool? ?? false;
          if (connected) _markOnline();
        });
  }

  @override
  Stream<UserPresence> watch(String userId) {
    return _database.ref('presence/$userId').onValue.map((event) {
      final value = event.snapshot.value;
      if (value is! Map<Object?, Object?>) {
        return const UserPresence(value: PresenceValue.offline);
      }
      final milliseconds = value['lastChanged'];
      return UserPresence(
        value: value['state'] == 'online'
            ? PresenceValue.online
            : PresenceValue.offline,
        lastChanged: milliseconds is num
            ? DateTime.fromMillisecondsSinceEpoch(milliseconds.toInt())
            : null,
      );
    });
  }

  @override
  Future<void> setForeground(bool foreground) async {
    final reference = _presenceReference;
    if (reference == null) return;
    if (foreground) {
      await _markOnline();
    } else {
      await reference.set(_offline);
    }
  }

  @override
  Future<void> stop() async {
    await _connectionSubscription?.cancel();
    _connectionSubscription = null;
    final reference = _presenceReference;
    _presenceReference = null;
    if (reference != null) {
      await reference.onDisconnect().cancel();
      await reference.set(_offline);
    }
  }
}

class MemoryPresenceRepository implements PresenceRepository {
  final _controller = StreamController<UserPresence>.broadcast();
  UserPresence _presence = const UserPresence(value: PresenceValue.offline);

  @override
  Future<void> start(String userId) async {
    _presence = UserPresence(
      value: PresenceValue.online,
      lastChanged: DateTime.now(),
    );
    _controller.add(_presence);
  }

  @override
  Stream<UserPresence> watch(String userId) async* {
    yield _presence;
    yield* _controller.stream;
  }

  @override
  Future<void> setForeground(bool foreground) async {
    _presence = UserPresence(
      value: foreground ? PresenceValue.online : PresenceValue.offline,
      lastChanged: DateTime.now(),
    );
    _controller.add(_presence);
  }

  @override
  Future<void> stop() => setForeground(false);
}
