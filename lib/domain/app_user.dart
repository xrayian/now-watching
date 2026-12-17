class AppUser {
  const AppUser({
    required this.uid,
    required this.name,
    this.email,
    this.photoUrl,
    this.isGuest = false,
  });

  final String uid;
  final String name;
  final String? email;
  final String? photoUrl;
  final bool isGuest;

  String get firstName {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'you';
    return trimmed.split(RegExp(r'\s+')).first;
  }
}

class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}
