import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

typedef SignIn = Future<void> Function(String email, String password);
typedef UpdatePassword = Future<void> Function(
  String newPassword, {
  String? currentPassword,
});

class LoginFailure implements Exception {
  const LoginFailure(this.code);

  final String code;
}

class AuthService {
  const AuthService(this._auth, this._firestore);

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  Future<void> signOut() => _auth.signOut();

  Future<void> updatePassword(
    String newPassword, {
    String? currentPassword,
  }) async {
    final user = _auth.currentUser;
    final email = user?.email;
    if (user == null || email == null) {
      throw FirebaseAuthException(code: 'no-current-user');
    }
    if (currentPassword != null) {
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: email, password: currentPassword),
      );
    }
    await user.updatePassword(newPassword);
  }

  Future<void> signIn(String email, String password) async {
    if (_auth.currentUser != null) {
      await _auth.signOut();
    }

    final credential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );

    var profileVerified = false;
    try {
      final user = credential.user;
      if (user == null) {
        throw const LoginFailure('auth-user-missing');
      }

      final profile = await _firestore
          .collection('users')
          .doc(user.uid)
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 15));
      if (!profile.exists) {
        throw const LoginFailure('profile-not-found');
      }
      profileVerified = true;
    } finally {
      if (!profileVerified) {
        await _auth.signOut();
      }
    }
  }
}
