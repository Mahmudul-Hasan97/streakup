import 'package:firebase_core/firebase_core.dart' show FirebaseException;

// Turns auth / Firestore errors into short messages a user can understand.
// FirebaseAuthException extends FirebaseException, so one check covers both.

/// Thrown by AuthRepository.register when the username is already reserved.
class UsernameTakenException implements Exception {
  final String username;
  const UsernameTakenException(this.username);

  @override
  String toString() => 'UsernameTakenException: $username';
}

const String msgWrongCredentials = 'Incorrect email or password.';
const String msgInvalidEmail = 'Please enter a valid email address.';
const String msgEmailInUse = 'An account already exists for this email.';
const String msgWeakPassword = 'Password is too weak. Use at least 6 characters.';
const String msgUsernameTaken = 'That username is already taken.';
const String msgNetwork = 'No internet connection. Please try again.';
const String msgTooManyRequests = 'Too many attempts. Please try again later.';
const String msgUserDisabled = 'This account has been disabled.';
const String msgUnknown = 'Something went wrong. Please try again.';

/// Friendly message for any error thrown during register / login / logout.
String authErrorMessage(Object error) {
  if (error is UsernameTakenException) return msgUsernameTaken;
  if (error is FirebaseException) {
    switch (error.code) {
      // Newer SDKs return 'invalid-credential' for all three cases
      // (so attackers cannot tell which emails have accounts).
      case 'wrong-password':
      case 'user-not-found':
      case 'invalid-credential':
        return msgWrongCredentials;
      case 'invalid-email':
        return msgInvalidEmail;
      case 'email-already-in-use':
        return msgEmailInUse;
      case 'weak-password':
        return msgWeakPassword;
      case 'too-many-requests':
        return msgTooManyRequests;
      case 'user-disabled':
        return msgUserDisabled;
      // 'network-request-failed' comes from Auth; the others from Firestore.
      case 'network-request-failed':
      case 'unavailable':
      case 'deadline-exceeded':
        return msgNetwork;
    }
  }
  return msgUnknown;
}
