import 'dart:async';

// Only the User type is needed here; all Firebase calls go through the repo.
import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:material_ui/material_ui.dart';

import '../models/app_user.dart';
import '../repositories/auth_repository.dart';
import '../utils/auth_errors.dart';

/// What AuthGate should show.
enum AuthStatus { unknown, signedOut, signedIn }

/// Session + live profile. Widgets use this, never FirebaseAuth directly.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._repo) {
    _authSub = _repo.authStateChanges.listen(
      _onAuthChanged,
      onError: (Object e) => _setError(authErrorMessage(e)),
    );
  }

  final AuthRepository _repo;
  StreamSubscription<User?>? _authSub;
  StreamSubscription<AppUser?>? _profileSub;

  User? _user;
  AppUser? _profile;
  bool _authChecked = false; // first auth event received?
  bool _profileLoaded = false; // first profile event received?
  bool _registering = false;
  bool _busy = false;
  String? _errorMessage;

  User? get user => _user;
  String? get uid => _user?.uid;

  /// Null while loading or if the /users doc is missing ("Unknown user").
  AppUser? get profile => _profile;
  bool get isProfileLoading => _user != null && !_profileLoaded;

  /// True while a register/login/logout is running — disable buttons.
  bool get isBusy => _busy;
  String? get errorMessage => _errorMessage;

  AuthStatus get status {
    if (!_authChecked) return AuthStatus.unknown;
    // While registering, Firebase already reports "signed in" before the
    // username transaction finishes. Stay on the auth screens until done.
    if (_user == null || _registering) return AuthStatus.signedOut;
    return AuthStatus.signedIn;
  }

  void _onAuthChanged(User? user) {
    _authChecked = true;
    if (user == null) {
      _clearSession();
    } else if (user.uid != _user?.uid) {
      _user = user;
      _listenToProfile(user.uid);
    }
    notifyListeners();
  }

  void _listenToProfile(String uid) {
    _profileSub?.cancel();
    _profile = null;
    _profileLoaded = false;
    _profileSub = _repo.userStream(uid).listen(
      (profile) {
        _profile = profile;
        _profileLoaded = true;
        notifyListeners();
      },
      onError: (Object e) {
        _profileLoaded = true;
        _setError(authErrorMessage(e));
      },
    );
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required String username,
  }) {
    return _run(() async {
      _registering = true;
      try {
        await _repo.register(
          name: name,
          email: email,
          password: password,
          username: username,
        );
      } finally {
        _registering = false;
      }
    });
  }

  Future<bool> login({required String email, required String password}) {
    return _run(() => _repo.login(email: email, password: password));
  }

  /// Cancels the profile listener and clears state BEFORE signing out,
  /// so no listener fires for a user who is already gone.
  Future<bool> logout() {
    return _run(() async {
      _clearSession();
      notifyListeners();
      await _repo.logout();
    });
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  /// Runs [action] with the busy flag set. Returns true on success.
  /// A second tap while busy is ignored.
  Future<bool> _run(Future<void> Function() action) async {
    if (_busy) return false;
    _busy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await action();
      return true;
    } catch (e) {
      _errorMessage = authErrorMessage(e);
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  void _clearSession() {
    _profileSub?.cancel();
    _profileSub = null;
    _user = null;
    _profile = null;
    _profileLoaded = false;
  }

  void _setError(String message) {
    _errorMessage = message;
    notifyListeners();
  }

  @override
  void dispose() {
    _profileSub?.cancel();
    _authSub?.cancel();
    super.dispose();
  }
}
