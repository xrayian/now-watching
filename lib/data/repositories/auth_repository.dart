import '../../domain/app_user.dart';

abstract interface class AuthRepository {
  bool get supportsAccounts;
  bool get supportsGoogle;
  bool get supportsApple;
  Stream<AppUser?> changes();
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  });
  Future<void> signIn({required String email, required String password});
  Future<void> sendPasswordReset(String email);
  Future<void> signInWithGoogle();
  Future<void> signInWithApple();
  Future<void> continueAsGuest();
  Future<void> signOut();
}
