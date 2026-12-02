import 'package:firebase_core/firebase_core.dart' show FirebaseException;

// Decides whether an error means "no / bad internet", so a provider can
// set an `isOffline` flag and the screen can show OfflineBanner.

/// Error codes Firebase uses when the server cannot be reached.
/// 'network-request-failed' comes from Auth, the others from Firestore.
const Set<String> offlineErrorCodes = {
  'unavailable',
  'deadline-exceeded',
  'network-request-failed',
};

/// True if [error] is a Firebase error caused by a missing or slow connection.
bool isOfflineError(Object? error) {
  return error is FirebaseException && offlineErrorCodes.contains(error.code);
}
