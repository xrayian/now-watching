import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../app/env.dart';
import '../../domain/app_user.dart';
import 'auth_repository.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth})
    : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;
  Future<void>? _googleReady;

  @override
  bool get supportsAccounts => true;

  @override
  bool get supportsGoogle => Env.hasGoogleSignIn;

  @override
  bool get supportsApple => Env.appleSignIn;

  @override
  Stream<AppUser?> changes() => _auth.userChanges().map(
    (user) => user == null
        ? null
        : AppUser(
            uid: user.uid,
            name: user.displayName ?? '',
            email: user.email,
            photoUrl: _photo(user.photoURL),
          ),
  );

  @override
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) => _guard(() async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await cred.user?.updateDisplayName(name.trim());
  });

  @override
  Future<void> signIn({required String email, required String password}) =>
      _guard(
        () => _auth.signInWithEmailAndPassword(
          email: email.trim(),
          password: password,
        ),
      );

  @override
  Future<void> sendPasswordReset(String email) =>
      _guard(() => _auth.sendPasswordResetEmail(email: email.trim()));

  @override
  Future<void> signInWithGoogle() => _guard(() async {
    await (_googleReady ??= GoogleSignIn.instance.initialize(
      clientId: Env.googleIosClientId.isEmpty ? null : Env.googleIosClientId,
      serverClientId: Env.googleServerClientId.isEmpty
          ? null
          : Env.googleServerClientId,
    ));
    try {
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw const AuthFailure('Google didn’t return a sign-in token. Try again.');
      }
      await _auth.signInWithCredential(
        GoogleAuthProvider.credential(idToken: idToken),
      );
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return;
      throw const AuthFailure('Google sign-in didn’t finish. Try again.');
    }
  });

  @override
  Future<void> signInWithApple() => _guard(() async {
    final provider = AppleAuthProvider()
      ..addScope('email')
      ..addScope('name');
    await _auth.signInWithProvider(provider);
  });

  @override
  Future<void> continueAsGuest() => _guard(_auth.signInAnonymously);

  @override
  Future<void> signOut() async {
    if (_googleReady != null) await GoogleSignIn.instance.signOut();
    await _auth.signOut();
  }

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_message(e.code));
    }
  }

  static String _message(String code) => switch (code) {
    'invalid-email' => 'That email looks incomplete. Check for a missing @ or dot.',
    'email-already-in-use' => 'There’s already an account with that email. Try signing in.',
    'weak-password' => 'Use at least 8 characters for your password.',
    'user-not-found' || 'wrong-password' || 'invalid-credential' =>
      'That email and password don’t match. Check them and try again.',
    'user-disabled' => 'This account has been turned off.',
    'too-many-requests' => 'Too many tries. Wait a minute, then try again.',
    'network-request-failed' => 'You’re offline. Connect and try again.',
    'canceled' || 'web-context-canceled' => 'Sign-in was cancelled.',
    'operation-not-allowed' => 'This way of signing in isn’t turned on yet.',
    _ => 'Something went wrong signing in. Try again.',
  };

  static String? _photo(String? url) {
    if (url == null || url.isEmpty) return null;
    return url.contains('googleusercontent.com')
        ? url.replaceFirst(RegExp(r'=s\d+(-c)?$'), '=s256-c')
        : url;
  }
}
