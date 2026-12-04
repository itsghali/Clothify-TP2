import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'auth_service.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._signIn, this._signOut);

  final SignIn _signIn;
  final Future<void> Function() _signOut;

  bool _isSubmitting = false;
  bool _isSignedIn = false;
  String? _error;

  bool get isSubmitting => _isSubmitting;
  bool get isSignedIn => _isSignedIn;
  String? get error => _error;

  Future<void> signOut() async {
    await _signOut();
    _isSignedIn = false;
    _error = null;
    notifyListeners();
  }

  Future<void> signIn(String email, String password) async {
    if (_isSubmitting || _isSignedIn) return;

    _isSubmitting = true;
    _error = null;
    notifyListeners();

    try {
      await _signIn(email, password);
      _isSignedIn = true;
    } on LoginFailure catch (error) {
      _reportFailure(error.code);
    } on FirebaseException catch (error) {
      _reportFailure('${error.plugin}/${error.code}');
    } on TimeoutException {
      _reportFailure('profile-check-timeout');
    } catch (_) {
      _reportFailure('unknown');
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  void _reportFailure(String code) {
    debugPrint('Clothify sign-in failed ($code)');
    _error = 'Connexion impossible. Vérifiez vos identifiants et réessayez.';
  }
}
