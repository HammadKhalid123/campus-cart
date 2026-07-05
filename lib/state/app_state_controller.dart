import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class AppStateController extends ChangeNotifier {
  StreamSubscription<User?>? _authSubscription;

  User? _currentUser;

  User? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;

  void start() {
    _authSubscription ??= FirebaseAuth.instance.authStateChanges().listen(
      (user) {
        if (_currentUser?.uid == user?.uid) return;
        _currentUser = user;
        notifyListeners();
      },
    );

    _currentUser = FirebaseAuth.instance.currentUser;
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}