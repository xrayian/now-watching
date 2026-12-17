import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/app_user.dart';
import 'auth_repository.dart';

class LocalAuthRepository implements AuthRepository {
  LocalAuthRepository(this._prefs);

  static const _key = 'guest.active';

  final SharedPreferences _prefs;
  final _changes = StreamController<AppUser?>.broadcast();

  AppUser? get _current =>
      (_prefs.getBool(_key) ?? false) ? const AppUser(uid: 'local', name: '', isGuest: true) : null;

  @override
  bool get supportsAccounts => false;

  @override
  bool get supportsGoogle => false;

  @override
  bool get supportsApple => false;

  @override
  Stream<AppUser?> changes() async* {
    yield _current;
    yield* _changes.stream;
  }

  @override
  Future<void> continueAsGuest() async {
    await _prefs.setBool(_key, true);
    _changes.add(_current);
  }

  @override
  Future<void> sendPasswordReset(String email) =>
      throw const AuthFailure('Accounts aren’t available in this build.');

  @override
  Future<void> signOut() async {
    await _prefs.remove(_key);
    _changes.add(null);
  }

  @override
  Future<void> signIn({required String email, required String password}) =>
      throw const AuthFailure('Accounts aren’t available in this build.');

  @override
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) => throw const AuthFailure('Accounts aren’t available in this build.');

  @override
  Future<void> signInWithGoogle() =>
      throw const AuthFailure('Google sign-in isn’t available in this build.');

  @override
  Future<void> signInWithApple() =>
      throw const AuthFailure('Apple sign-in isn’t available in this build.');
}
