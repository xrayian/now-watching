import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/app_user.dart';
import '../../state/core_providers.dart';

enum AuthMethod { email, google, apple, guest }

class AuthFormState {
  const AuthFormState({
    this.name = '',
    this.email = '',
    this.password = '',
    this.showPassword = false,
    this.busy,
    this.error,
    this.emailTouched = false,
  });

  final String name;
  final String email;
  final String password;
  final bool showPassword;
  final AuthMethod? busy;
  final String? error;
  final bool emailTouched;

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  bool get emailValid => _emailPattern.hasMatch(email.trim());
  bool get showEmailError => emailTouched && email.isNotEmpty && !emailValid;
  bool get canSignUp =>
      name.trim().isNotEmpty && emailValid && password.length >= 8 && busy == null;
  bool get canSignIn => emailValid && password.isNotEmpty && busy == null;

  AuthFormState copyWith({
    String? name,
    String? email,
    String? password,
    bool? showPassword,
    AuthMethod? busy,
    bool clearBusy = false,
    String? error,
    bool clearError = false,
    bool? emailTouched,
  }) => AuthFormState(
    name: name ?? this.name,
    email: email ?? this.email,
    password: password ?? this.password,
    showPassword: showPassword ?? this.showPassword,
    busy: clearBusy ? null : (busy ?? this.busy),
    error: clearError ? null : (error ?? this.error),
    emailTouched: emailTouched ?? this.emailTouched,
  );
}

final authFormProvider = NotifierProvider.autoDispose<AuthFormNotifier, AuthFormState>(
  AuthFormNotifier.new,
);

class AuthFormNotifier extends Notifier<AuthFormState> {
  @override
  AuthFormState build() => const AuthFormState();

  void setName(String v) => state = state.copyWith(name: v, clearError: true);
  void setEmail(String v) => state = state.copyWith(email: v, clearError: true);
  void setPassword(String v) =>
      state = state.copyWith(password: v, clearError: true);
  void touchEmail() => state = state.copyWith(emailTouched: true);
  void togglePassword() =>
      state = state.copyWith(showPassword: !state.showPassword);

  Future<void> _run(AuthMethod method, Future<void> Function() action) async {
    if (state.busy != null) return;
    state = state.copyWith(busy: method, clearError: true);
    try {
      await action();
      if (ref.mounted) state = state.copyWith(clearBusy: true);
    } on AuthFailure catch (e) {
      if (ref.mounted) state = state.copyWith(clearBusy: true, error: e.message);
    }
  }

  Future<void> signUp() {
    final repo = ref.read(authRepositoryProvider);
    return _run(
      AuthMethod.email,
      () => repo.signUp(
        name: state.name,
        email: state.email,
        password: state.password,
      ),
    );
  }

  Future<void> signIn() {
    final repo = ref.read(authRepositoryProvider);
    return _run(
      AuthMethod.email,
      () => repo.signIn(email: state.email, password: state.password),
    );
  }

  Future<void> google() {
    final repo = ref.read(authRepositoryProvider);
    return _run(AuthMethod.google, repo.signInWithGoogle);
  }

  Future<void> apple() {
    final repo = ref.read(authRepositoryProvider);
    return _run(AuthMethod.apple, repo.signInWithApple);
  }

  Future<void> guest() {
    final repo = ref.read(authRepositoryProvider);
    return _run(AuthMethod.guest, repo.continueAsGuest);
  }
}
