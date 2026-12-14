import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthAccount {
  const AuthAccount({
    required this.id,
    required this.email,
    required this.displayName,
    required this.emailVerified,
    required this.providers,
    this.photoUrl,
  });

  final String id;
  final String email;
  final String displayName;
  final String? photoUrl;
  final bool emailVerified;
  final List<String> providers;
}

abstract class AuthRepository {
  Stream<AuthAccount?> authStateChanges();
  Future<void> signIn({required String email, required String password});
  Future<void> register({
    required String name,
    required String email,
    required String password,
  });
  Future<void> signInWithGoogle();
  Future<void> sendPasswordResetEmail(String email);
  Future<void> signOut();
}

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  AuthAccount? _mapUser(User? user) {
    if (user == null) return null;
    return AuthAccount(
      id: user.uid,
      email: user.email ?? '',
      displayName: user.displayName?.trim().isNotEmpty == true
          ? user.displayName!
          : (user.email?.split('@').first ?? 'User'),
      photoUrl: user.photoURL,
      emailVerified: user.emailVerified,
      providers: user.providerData
          .map((provider) => provider.providerId)
          .toList(growable: false),
    );
  }

  @override
  Stream<AuthAccount?> authStateChanges() =>
      _auth.userChanges().asyncMap((user) async {
        if (user != null) await _ensureProfile(user);
        return _mapUser(user);
      });

  Future<void> _ensureProfile(User user, {String? preferredName}) async {
    final reference = _firestore.collection('users').doc(user.uid);
    final snapshot = await reference.get();
    final name = preferredName?.trim().isNotEmpty == true
        ? preferredName!.trim()
        : (user.displayName?.trim().isNotEmpty == true
              ? user.displayName!
              : (user.email?.split('@').first ?? 'User'));

    if (!snapshot.exists) {
      await reference.set({
        'displayName': name,
        'email': user.email ?? '',
        'photoUrl': user.photoURL,
        'role': 'customer',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } else {
      await reference.update({
        'displayName': name,
        'photoUrl': user.photoURL,
      });
    }
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await _ensureProfile(credential.user!);
  }

  @override
  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await credential.user!.updateDisplayName(name.trim());
    await _ensureProfile(credential.user!, preferredName: name);
  }

  @override
  Future<void> signInWithGoogle() async {
    final account = await GoogleSignIn.instance.authenticate();
    final authentication = account.authentication;
    final credential = GoogleAuthProvider.credential(
      idToken: authentication.idToken,
    );
    final result = await _auth.signInWithCredential(credential);
    await _ensureProfile(result.user!);
  }

  @override
  Future<void> sendPasswordResetEmail(String email) {
    return _auth.sendPasswordResetEmail(email: email.trim());
  }

  @override
  Future<void> signOut() async {
    await GoogleSignIn.instance.signOut();
    await _auth.signOut();
  }
}

class MemoryAuthRepository implements AuthRepository {
  MemoryAuthRepository({AuthAccount? initialAccount})
    : _account = initialAccount;

  AuthAccount? _account;
  final _controller = StreamController<AuthAccount?>.broadcast();

  static const manager = AuthAccount(
    id: 'manager-test-user',
    email: 'manager@example.com',
    displayName: 'Manager',
    emailVerified: true,
    providers: ['password'],
  );

  @override
  Stream<AuthAccount?> authStateChanges() async* {
    yield _account;
    yield* _controller.stream;
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    _account = manager;
    _controller.add(_account);
  }

  @override
  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    _account = AuthAccount(
      id: 'registered-test-user',
      email: email,
      displayName: name,
      emailVerified: false,
      providers: const ['password'],
    );
    _controller.add(_account);
  }

  @override
  Future<void> signInWithGoogle() async {
    _account = const AuthAccount(
      id: 'google-test-user',
      email: 'google@example.com',
      displayName: 'Google User',
      emailVerified: true,
      providers: ['google.com'],
    );
    _controller.add(_account);
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {}

  @override
  Future<void> signOut() async {
    _account = null;
    _controller.add(null);
  }

  Future<void> close() => _controller.close();
}
