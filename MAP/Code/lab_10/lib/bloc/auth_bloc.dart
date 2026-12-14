import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../data/auth_repository.dart';
import '../services/analytics_service.dart';

part 'auth_event.dart';
part 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({
    required AuthRepository repository,
    required AnalyticsService analytics,
    Future<void> Function()? beforeSignOut,
  }) : _repository = repository,
       _analytics = analytics,
       _beforeSignOut = beforeSignOut,
       super(const AuthInitial()) {
    on<AuthStarted>(_onStarted);
    on<_AuthAccountChanged>(_onAccountChanged);
    on<_AuthStreamFailed>(_onStreamFailed);
    on<EmailSignInSubmitted>(_onEmailSignIn);
    on<RegistrationSubmitted>(_onRegistration);
    on<GoogleSignInSubmitted>(_onGoogleSignIn);
    on<PasswordResetSubmitted>(_onPasswordReset);
    on<SignOutSubmitted>(_onSignOut);
  }

  final AuthRepository _repository;
  final AnalyticsService _analytics;
  final Future<void> Function()? _beforeSignOut;
  StreamSubscription<AuthAccount?>? _subscription;

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    emit(const AuthLoadInProgress());
    await _subscription?.cancel();
    _subscription = _repository.authStateChanges().listen(
      (account) => add(_AuthAccountChanged(account)),
      onError: (Object error, StackTrace stackTrace) =>
          add(_AuthStreamFailed(error)),
    );
  }

  void _onAccountChanged(_AuthAccountChanged event, Emitter<AuthState> emit) {
    final account = event.account;
    emit(
      account == null
          ? const AuthUnauthenticated()
          : AuthAuthenticated(account),
    );
  }

  void _onStreamFailed(_AuthStreamFailed event, Emitter<AuthState> emit) {
    emit(AuthFailure(_message(event.error)));
  }

  Future<void> _onEmailSignIn(
    EmailSignInSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    await _run(
      emit,
      operation: () => _repository.signIn(
        email: event.email,
        password: event.password,
      ),
      analyticsEvent: 'login_email',
    );
  }

  Future<void> _onRegistration(
    RegistrationSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    await _run(
      emit,
      operation: () => _repository.register(
        name: event.name,
        email: event.email,
        password: event.password,
      ),
      analyticsEvent: 'registration_completed',
    );
  }

  Future<void> _onGoogleSignIn(
    GoogleSignInSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    await _run(
      emit,
      operation: _repository.signInWithGoogle,
      analyticsEvent: 'login_google',
    );
  }

  Future<void> _onPasswordReset(
    PasswordResetSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    final previous = state;
    if (previous is! AuthAuthenticated) {
      emit(const AuthLoadInProgress());
    }
    try {
      await _repository.sendPasswordResetEmail(event.email);
      await _analytics.log('password_reset_requested');
      const message = 'Password reset link has been sent.';
      emit(
        previous is AuthAuthenticated
            ? AuthAuthenticated(previous.account, message: message)
            : const AuthUnauthenticated(message: message),
      );
    } catch (error) {
      final message = _message(error);
      emit(
        previous is AuthAuthenticated
            ? AuthAuthenticated(previous.account, message: message)
            : AuthFailure(message),
      );
    }
  }

  Future<void> _onSignOut(
    SignOutSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    final previous = state;
    emit(const AuthLoadInProgress());
    try {
      await _beforeSignOut?.call();
      await _repository.signOut();
      await _analytics.log('logout_completed');
    } catch (error) {
      final message = _message(error);
      emit(
        previous is AuthAuthenticated
            ? AuthAuthenticated(previous.account, message: message)
            : AuthFailure(message),
      );
    }
  }

  Future<void> _run(
    Emitter<AuthState> emit, {
    required Future<void> Function() operation,
    required String analyticsEvent,
  }) async {
    emit(const AuthLoadInProgress());
    try {
      await operation();
      await _analytics.log(analyticsEvent);
    } catch (error) {
      emit(AuthFailure(_message(error)));
    }
  }

  String _message(Object error) {
    final text = error.toString();
    return text.replaceFirst(RegExp(r'^\w*Exception:\s*'), '');
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
