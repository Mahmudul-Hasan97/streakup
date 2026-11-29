import 'package:cloud_firestore/cloud_firestore.dart';
// Hide firebase_auth's own AuthProvider class so it never clashes with ours.
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;

import '../models/app_user.dart';
import '../utils/auth_errors.dart';
import '../utils/date_utils.dart';
import '../utils/validators.dart';

/// The ONLY place that talks to Firebase Auth for the account feature.
/// Passwords go straight to Firebase Auth and are never written to Firestore.
class AuthRepository {
  AuthRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _auth = auth ?? FirebaseAuth.instance,
        _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');
  CollectionReference<Map<String, dynamic>> get _usernames =>
      _db.collection('usernames');

  /// Emits the signed-in user, or null when signed out.
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Live profile from /users/{uid}. Emits null if the document is missing.
  Stream<AppUser?> userStream(String uid) {
    return _users
        .doc(uid)
        .snapshots()
        .map((doc) => doc.exists ? AppUser.fromDoc(doc) : null);
  }

  /// Creates the Auth account, then reserves the username and creates the
  /// profile in ONE transaction. If that fails (e.g. username taken), the new
  /// Auth account is deleted again and the error is rethrown.
  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String username,
  }) async {
    final cleanName = name.trim();
    final cleanEmail = email.trim();
    final cleanUsername = normalizeUsername(username);

    // 1. Auth account first, so the Firestore writes run as this user
    //    (security rules will require request.auth.uid == userId).
    final credential = await _auth.createUserWithEmailAndPassword(
      email: cleanEmail,
      password: password,
    );
    final user = credential.user!;

    try {
      // 2. Transaction: two people picking the same username at the same
      //    moment cannot both succeed.
      final reserved = await _db.runTransaction<bool>((tx) async {
        final usernameRef = _usernames.doc(cleanUsername);
        final usernameDoc = await tx.get(usernameRef);
        if (usernameDoc.exists) return false;

        tx.set(usernameRef, {'userId': user.uid});
        tx.set(
          _users.doc(user.uid),
          AppUser(
            id: user.uid,
            name: cleanName,
            username: cleanUsername,
            email: cleanEmail,
            weekKey: weekKey(DateTime.now()),
          ).toMap(), // createdAt = FieldValue.serverTimestamp()
        );
        return true;
      });

      if (!reserved) throw UsernameTakenException(cleanUsername);
    } catch (_) {
      // 3. Roll back so the email can be used again.
      await _deleteNewAccount(user);
      rethrow;
    }
  }

  Future<void> login({required String email, required String password}) {
    return _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> logout() => _auth.signOut();

  /// Deletes a just-created account. If that fails (e.g. offline), at least
  /// sign out so the app never stays signed in without a profile.
  Future<void> _deleteNewAccount(User user) async {
    try {
      await user.delete();
    } catch (_) {
      try {
        await _auth.signOut();
      } catch (_) {
        // Nothing else we can do; the original error is rethrown by caller.
      }
    }
  }
}
