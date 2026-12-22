import 'player.dart';
import 'role_type.dart';

class LeaderboardEntry {
  final String playerKey;
  final String playerName;
  final String? avatarEmoji;
  final int? avatarColorValue;
  final int totalScore;
  final int wins;
  final int roundsPlayed;
  final int lastRoundDelta;

  const LeaderboardEntry({
    required this.playerKey,
    required this.playerName,
    this.avatarEmoji,
    this.avatarColorValue,
    this.totalScore = 0,
    this.wins = 0,
    this.roundsPlayed = 0,
    this.lastRoundDelta = 0,
  });

  LeaderboardEntry copyWith({
    String? playerKey,
    String? playerName,
    String? avatarEmoji,
    int? avatarColorValue,
    int? totalScore,
    int? wins,
    int? roundsPlayed,
    int? lastRoundDelta,
  }) {
    return LeaderboardEntry(
      playerKey: playerKey ?? this.playerKey,
      playerName: playerName ?? this.playerName,
      avatarEmoji: avatarEmoji ?? this.avatarEmoji,
      avatarColorValue: avatarColorValue ?? this.avatarColorValue,
      totalScore: totalScore ?? this.totalScore,
      wins: wins ?? this.wins,
      roundsPlayed: roundsPlayed ?? this.roundsPlayed,
      lastRoundDelta: lastRoundDelta ?? this.lastRoundDelta,
    );
  }

  /// Menghitung poin untuk 1 ronde yang selesai berdasarkan role pemenang:
  /// - Civilian menang: +2 (+1 jika masih hidup)
  /// - Undercover menang: +4 (+1 jika masih hidup)
  /// - Mr. White menang: +5 (+1 jika masih hidup)
  static int pointsForPlayer(Player player, RoleType winner) {
    if (player.role != winner) return 0;
    final base = switch (winner) {
      RoleType.civilian => 2,
      RoleType.undercover => 4,
      RoleType.mrWhite => 5,
    };
    final survivalBonus = player.isAlive ? 1 : 0;
    return base + survivalBonus;
  }

  /// Mengakumulasi skor ronde ini ke leaderboard yang ada dan mengurutkannya.
  static List<LeaderboardEntry> applyRoundResult({
    required List<LeaderboardEntry> current,
    required List<Player> players,
    required RoleType winner,
    required bool usePlayerIdAsKey,
  }) {
    final byKey = <String, LeaderboardEntry>{
      for (final entry in current) entry.playerKey: entry,
    };

    for (final player in players) {
      final key = usePlayerIdAsKey
          ? player.id
          : player.name.trim().toLowerCase();
      final delta = pointsForPlayer(player, winner);
      final didWin = player.role == winner;
      final existing = byKey[key];

      if (existing == null) {
        byKey[key] = LeaderboardEntry(
          playerKey: key,
          playerName: player.name,
          avatarEmoji: player.avatarEmoji,
          avatarColorValue: player.avatarColorValue,
          totalScore: delta,
          wins: didWin ? 1 : 0,
          roundsPlayed: 1,
          lastRoundDelta: delta,
        );
      } else {
        byKey[key] = existing.copyWith(
          playerName: player.name,
          avatarEmoji: player.avatarEmoji ?? existing.avatarEmoji,
          avatarColorValue:
              player.avatarColorValue ?? existing.avatarColorValue,
          totalScore: existing.totalScore + delta,
          wins: existing.wins + (didWin ? 1 : 0),
          roundsPlayed: existing.roundsPlayed + 1,
          lastRoundDelta: delta,
        );
      }
    }

    final sorted = byKey.values.toList()
      ..sort((a, b) {
        final scoreCmp = b.totalScore.compareTo(a.totalScore);
        if (scoreCmp != 0) return scoreCmp;
        final winCmp = b.wins.compareTo(a.wins);
        if (winCmp != 0) return winCmp;
        return a.playerName.compareTo(b.playerName);
      });
    return sorted;
  }
}
