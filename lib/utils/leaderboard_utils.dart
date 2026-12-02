import '../models/app_user.dart';
import 'date_utils.dart';

// Pure leaderboard logic (no Firebase), so it can be unit tested.

/// One row of the weekly leaderboard.
class LeaderboardEntry {
  final AppUser user;
  final int score;
  final int rank; // 1-based; equal scores share a rank
  final bool isMe;

  const LeaderboardEntry({
    required this.user,
    required this.score,
    required this.rank,
    required this.isMe,
  });
}

/// weeklyScore is denormalized and only reset when its owner next checks in.
/// If the stored weekKey is from an older week, the score no longer counts.
int effectiveWeeklyScore(AppUser user, {DateTime? now}) {
  return user.weekKey == weekKey(now ?? DateTime.now()) ? user.weeklyScore : 0;
}

/// Ranks [me] and [friends] by this week's score (highest first).
/// Ties share a rank and are ordered by name, so the list is stable.
List<LeaderboardEntry> buildLeaderboard({
  required AppUser me,
  required List<AppUser> friends,
  DateTime? now,
}) {
  final rows = <({AppUser user, int score, bool isMe})>[
    (user: me, score: effectiveWeeklyScore(me, now: now), isMe: true),
    for (final f in friends)
      (user: f, score: effectiveWeeklyScore(f, now: now), isMe: false),
  ];
  rows.sort((a, b) {
    final byScore = b.score.compareTo(a.score);
    if (byScore != 0) return byScore;
    return a.user.name.toLowerCase().compareTo(b.user.name.toLowerCase());
  });

  final entries = <LeaderboardEntry>[];
  for (var i = 0; i < rows.length; i++) {
    final sameAsPrevious = i > 0 && rows[i].score == rows[i - 1].score;
    entries.add(LeaderboardEntry(
      user: rows[i].user,
      score: rows[i].score,
      rank: sameAsPrevious ? entries[i - 1].rank : i + 1,
      isMe: rows[i].isMe,
    ));
  }
  return entries;
}
