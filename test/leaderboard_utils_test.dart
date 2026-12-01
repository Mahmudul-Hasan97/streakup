import 'package:flutter_test/flutter_test.dart';
import 'package:streakup/models/app_user.dart';
import 'package:streakup/utils/leaderboard_utils.dart';

AppUser user(String id, String name, int score, String week) => AppUser(
      id: id,
      name: name,
      username: id,
      email: '$id@x.com',
      weeklyScore: score,
      weekKey: week,
    );

void main() {
  final now = DateTime(2026, 10, 10); // 2026-W41
  const week = '2026-W41';

  test('ranks by score, highest first, and marks me', () {
    final board = buildLeaderboard(
      me: user('me', 'Me', 3, week),
      friends: [user('a', 'Ann', 5, week), user('b', 'Bob', 1, week)],
      now: now,
    );
    expect(board.map((e) => e.user.id), ['a', 'me', 'b']);
    expect(board.map((e) => e.rank), [1, 2, 3]);
    expect(board[1].isMe, isTrue);
  });

  test('equal scores share a rank and are ordered by name', () {
    final board = buildLeaderboard(
      me: user('me', 'Zed', 2, week),
      friends: [user('a', 'Ann', 2, week), user('b', 'Bob', 0, week)],
      now: now,
    );
    expect(board.map((e) => e.user.name), ['Ann', 'Zed', 'Bob']);
    expect(board.map((e) => e.rank), [1, 1, 3]);
  });

  test('a score from an older week counts as 0', () {
    expect(effectiveWeeklyScore(user('a', 'A', 9, '2026-W40'), now: now), 0);
    expect(effectiveWeeklyScore(user('a', 'A', 9, week), now: now), 9);
  });

  test('no friends: only me on the board', () {
    final board =
        buildLeaderboard(me: user('me', 'Me', 0, week), friends: [], now: now);
    expect(board.length, 1);
    expect(board.single.rank, 1);
  });
}
