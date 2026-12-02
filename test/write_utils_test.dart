import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:streakup/utils/write_utils.dart';

void main() {
  const wait = Duration(milliseconds: 50);

  test('returns when the write finishes in time', () async {
    await settleWrite(Future.value(), onLateError: (_) => fail('no error'));
  });

  test('throws an error that arrives in time', () async {
    final write = Future<void>.error(StateError('boom'));
    expect(
      settleWrite(write, onLateError: (_) => fail('not late'), wait: wait),
      throwsStateError,
    );
  });

  test('stops waiting when offline and reports a late error', () async {
    final never = Completer<void>(); // like a queued offline write
    Object? late;
    await settleWrite(never.future, onLateError: (e) => late = e, wait: wait);
    expect(late, isNull); // we moved on without an error
    never.completeError(StateError('server said no'));
    await Future<void>.delayed(Duration.zero);
    expect(late, isA<StateError>());
  });
}
