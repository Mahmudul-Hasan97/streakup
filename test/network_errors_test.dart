import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuthException;
import 'package:firebase_core/firebase_core.dart' show FirebaseException;
import 'package:flutter_test/flutter_test.dart';
import 'package:streakup/utils/network_errors.dart';

void main() {
  FirebaseException firestoreError(String code) =>
      FirebaseException(plugin: 'cloud_firestore', code: code);

  group('isOfflineError', () {
    test('Firestore unavailable / deadline-exceeded are offline', () {
      expect(isOfflineError(firestoreError('unavailable')), isTrue);
      expect(isOfflineError(firestoreError('deadline-exceeded')), isTrue);
    });

    test('Auth network-request-failed is offline', () {
      expect(
        isOfflineError(FirebaseAuthException(code: 'network-request-failed')),
        isTrue,
      );
    });

    test('other Firebase errors are not offline', () {
      expect(isOfflineError(firestoreError('permission-denied')), isFalse);
      expect(isOfflineError(firestoreError('not-found')), isFalse);
    });

    test('non-Firebase errors and null are not offline', () {
      expect(isOfflineError(Exception('boom')), isFalse);
      expect(isOfflineError(null), isFalse);
    });
  });
}
