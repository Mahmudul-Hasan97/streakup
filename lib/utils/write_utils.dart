import 'dart:async';

/// How long a screen waits for the server before it moves on.
const Duration writeWait = Duration(seconds: 1);

/// Offline-safe write.
///
/// Firestore saves a write on the phone at once and sends it later, but the
/// returned Future only completes when the SERVER confirms. Offline that can
/// take forever, so a spinner would never stop.
///
/// This waits at most [wait] for [write]:
///  - finished in time        -> returns normally,
///  - failed in time          -> throws the error (the caller shows it),
///  - still running at [wait] -> returns normally (it is queued locally);
///    a later failure is passed to [onLateError] instead of being lost.
Future<void> settleWrite(
  Future<void> write, {
  required void Function(Object error) onLateError,
  Duration wait = writeWait,
}) {
  final settled = Completer<void>();
  final timer = Timer(wait, () {
    if (!settled.isCompleted) settled.complete();
  });

  write.then<void>(
    (_) {
      timer.cancel();
      if (!settled.isCompleted) settled.complete();
    },
    onError: (Object error, StackTrace stack) {
      timer.cancel();
      if (settled.isCompleted) {
        onLateError(error); // we already moved on
      } else {
        settled.completeError(error, stack);
      }
    },
  );
  return settled.future;
}
