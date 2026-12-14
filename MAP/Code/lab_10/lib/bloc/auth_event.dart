part of 'auth_bloc.dart';

sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => const [];
}

final class AuthStarted extends AuthEvent {
  const AuthStarted();
}

final class EmailSignInSubmitted extends AuthEvent {
  const EmailSignInSubmitted({required this.email, required this.password});

  final String email;
  final String password;

  @override
  List<Object> get props => [email, password];
}

final class RegistrationSubmitted extends AuthEvent {
  const RegistrationSubmitted({
    required this.name,
    required this.email,
    required this.password,
  });

  final String name;
  final String email;
  final String password;

  @override
  List<Object> get props => [name, email, password];
}

final class GoogleSignInSubmitted extends AuthEvent {
  const GoogleSignInSubmitted();
}

final class PasswordResetSubmitted extends AuthEvent {
  const PasswordResetSubmitted(this.email);

  final String email;

  @override
  List<Object> get props => [email];
}

final class SignOutSubmitted extends AuthEvent {
  const SignOutSubmitted();
}

final class _AuthAccountChanged extends AuthEvent {
  const _AuthAccountChanged(this.account);

  final AuthAccount? account;

  @override
  List<Object?> get props => [account];
}

final class _AuthStreamFailed extends AuthEvent {
  const _AuthStreamFailed(this.error);

  final Object error;
}
