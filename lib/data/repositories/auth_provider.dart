import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../app_config.dart';
import '../../models/user_profile.dart';
import 'auth_service.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._service) {
    if (AppConfig.firebaseConfigured && !AppConfig.useDemoData) {
      try {
        _authSub = FirebaseAuth.instance.authStateChanges().listen((User? user) {
          if (user != null && _user == null) {
            _user = UserProfile(
              uid: user.uid,
              displayName: user.displayName ?? user.email?.split('@').first ?? 'User',
              email: user.email ?? '',
              createdAt: DateTime.now(),
            );
            notifyListeners();
          }
        });
      } catch (_) {}
    }
  }

  final AuthService _service;
  StreamSubscription<User?>? _authSub;
  UserProfile? _user;
  bool _loading = false;
  String? _error;

  UserProfile? get user => _user;
  bool get loading => _loading;
  String? get error => _error;
  bool get isAuthenticated => _user != null;

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  Future<bool> signIn(String email, String password) async {
    return _run(() => _service.signIn(email: email, password: password));
  }

  Future<bool> register(
    String displayName,
    String email,
    String password,
  ) async {
    return _run(() => _service.register(
          displayName: displayName,
          email: email,
          password: password,
        ));
  }

  Future<void> sendPasswordReset(String email) =>
      _service.sendPasswordReset(email);

  Future<void> signOut() async {
    await _service.signOut();
    _user = null;
    notifyListeners();
  }

  Future<bool> _run(Future<UserProfile> Function() action) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _user = await action();
      return true;
    } catch (error) {
      _error = _message(error);
      return false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  String _message(Object error) {
    final String text = error.toString();
    if (text.contains('invalid-credential')) return 'Incorrect email or password.';
    if (text.contains('email-already-in-use')) return 'That email is already registered.';
    if (text.contains('network-request-failed')) return 'Check your internet connection.';
    return text.replaceFirst('Exception: ', '');
  }
}