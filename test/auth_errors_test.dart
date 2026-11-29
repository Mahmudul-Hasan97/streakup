import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuthException;
import 'package:firebase_core/firebase_core.dart' show FirebaseException;
import 'package:flutter_test/flutter_test.dart';
import 'package:streakup/utils/auth_errors.dart';

void main() {
  String authMsg(String code) =>
      authErrorMessage(FirebaseAuthException(code: code));

  group('authErrorMessage', () {
    test('wrong password / unknown user / invalid credential', () {
      expect(authMsg('wrong-password'), msgWrongCredentials);
      expect(authMsg('user-not-found'), msgWrongCredentials);
      expect(authMsg('invalid-credential'), msgWrongCredentials);
    });

    test('invalid email, email in use, weak password', () {
      expect(authMsg('invalid-email'), msgInvalidEmail);
      expect(authMsg('email-already-in-use'), msgEmailInUse);
      expect(authMsg('weak-password'), msgWeakPassword);
    });

    test('too many requests and disabled user', () {
      expect(authMsg('too-many-requests'), msgTooManyRequests);
      expect(authMsg('user-disabled'), msgUserDisabled);
    });

    test('username taken', () {
      expect(authErrorMessage(const UsernameTakenException('sam')),
          msgUsernameTaken);
    });

    test('network errors from Auth and Firestore', () {
      expect(authMsg('network-request-failed'), msgNetwork);
      expect(
        authErrorMessage(
            FirebaseException(plugin: 'cloud_firestore', code: 'unavailable')),
        msgNetwork,
      );
      expect(
        authErrorMessage(FirebaseException(
            plugin: 'cloud_firestore', code: 'deadline-exceeded')),
        msgNetwork,
      );
    });

    test('anything else falls back to a generic message', () {
      expect(authMsg('some-new-code'), msgUnknown);
      expect(authErrorMessage(Exception('boom')), msgUnknown);
      expect(authErrorMessage('not even an exception'), msgUnknown);
    });
  });
}
