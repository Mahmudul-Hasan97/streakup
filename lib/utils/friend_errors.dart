import 'package:firebase_core/firebase_core.dart' show FirebaseException;

import 'auth_errors.dart';

// Errors and friendly messages for the Friends feature.

/// Why a friend request could not be sent. Each value has a user message.
enum FriendFailure {
  invalidUsername('Enter a valid username (letters a-z, numbers, _).'),
  userNotFound('No user found with that username.'),
  selfRequest("You can't send a friend request to yourself."),
  alreadyFriends('You are already friends.'),
  alreadySent('You already sent this person a request. Waiting for a reply.');

  const FriendFailure(this.message);
  final String message;
}

class FriendException implements Exception {
  final FriendFailure failure;
  const FriendException(this.failure);

  @override
  String toString() => 'FriendException: ${failure.name}';
}

const String msgPermissionDenied =
    'You are not allowed to do that (the friendship may have changed).';

/// Friendly message for any error thrown by a friends action.
String friendErrorMessage(Object error) {
  if (error is FriendException) return error.failure.message;
  if (error is FirebaseException && error.code == 'permission-denied') {
    return msgPermissionDenied;
  }
  // Network and unknown errors share the auth messages.
  return authErrorMessage(error);
}
