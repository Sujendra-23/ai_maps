import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  Stream<User?> get userStream => FirebaseAuth.instance.authStateChanges();

  User? get currentUser => FirebaseAuth.instance.currentUser;

  Future<User?> signInWithGoogle() async {
    final result =
        await FirebaseAuth.instance.signInWithPopup(GoogleAuthProvider());
    return result.user;
  }

  Future<void> signOut() async {
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
  }
}
