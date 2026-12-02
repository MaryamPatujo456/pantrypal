import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/user_profile.dart';
import '../repositories/user_repository.dart';
import '../services/auth_service.dart';
import '../utils/error_messages.dart';

/// Tracks who is signed in and their profile document.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._auth, this._users) {
    _authSub = _auth.authStateChanges.listen(_onAuthChanged);
  }

  final AuthService _auth;
  final UserRepository _users;

  StreamSubscription<User?>? _authSub;
  StreamSubscription<UserProfile?>? _profileSub;

  User? _user;
  UserProfile? _profile;
  bool _initializing = true;
  bool _busy = false;
  bool _registering = false;

  User? get user => _user;
  String? get uid => _user?.uid;
  UserProfile? get profile => _profile;
  bool get isLoggedIn => _user != null;
  bool get isInitializing => _initializing;
  bool get isBusy => _busy;

  String get displayName {
    final name = _profile?.name ?? _user?.displayName ?? '';
    if (name.trim().isNotEmpty) return name.trim().split(' ').first;
    return 'there';
  }

  void _onAuthChanged(User? user) {
    _user = user;
    _profileSub?.cancel();
    _profile = null;
    if (user != null) {
      _profileSub = _users.watchProfile(user.uid).listen((p) {
        if (p == null && !_registering) {
          // Profile missing (e.g. created outside the app): create a default one.
          _users.saveProfile(UserProfile(
            uid: user.uid,
            name: user.displayName ?? user.email?.split('@').first ?? 'Friend',
            email: user.email ?? '',
            createdAt: DateTime.now(),
          ));
        }
        _profile = p;
        notifyListeners();
      }, onError: (Object e) => debugPrint('Profile stream error: $e'));
    }
    _initializing = false;
    notifyListeners();
  }

  Future<String?> _run(Future<void> Function() action) async {
    _busy = true;
    notifyListeners();
    try {
      await action();
      return null;
    } catch (e) {
      return ErrorMessages.from(e);
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<String?> signIn(String email, String password) =>
      _run(() => _auth.signIn(email, password));

  Future<String?> register(String name, String email, String password) => _run(() async {
        _registering = true;
        try {
          final user = await _auth.register(name, email, password);
          await _users.saveProfile(UserProfile(
            uid: user.uid,
            name: name.trim(),
            email: email.trim(),
            createdAt: DateTime.now(),
          ));
        } finally {
          _registering = false;
        }
      });

  Future<String?> sendPasswordReset(String email) => _run(() => _auth.sendPasswordReset(email));

  Future<String?> updateProfile(UserProfile updated) => _run(() => _users.saveProfile(updated));

  Future<void> signOut() => _auth.signOut();

  @override
  void dispose() {
    _authSub?.cancel();
    _profileSub?.cancel();
    super.dispose();
  }
}
