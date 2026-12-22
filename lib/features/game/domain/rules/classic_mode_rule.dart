import 'dart:math';

import '../entities/player.dart';
import '../entities/role_type.dart';
import '../entities/vote_result.dart';
import '../entities/word_pair.dart';
import 'game_mode_rule.dart';

class ClassicModeRule implements GameModeRule {
  @override
  String get modeId => 'classic';

  @override
  List<Player> assignRoles({
    required List<String> playerNames,
    required WordPair pair,
    required bool includeMrWhite,
    int? undercoverCount,
    int? mrWhiteCount,
    Random? random,
  }) {
    final rng = random ?? Random();
    final count = playerNames.length;

    final defaultUndercover = count >= 7 ? 2 : 1;
    final defaultMrWhite = (includeMrWhite && count >= 5) ? 1 : 0;

    final resolvedMrWhite = (mrWhiteCount ?? defaultMrWhite).clamp(
      0,
      (count - 2).clamp(0, count),
    );
    final maxUndercover = (count - resolvedMrWhite - 1).clamp(0, count);
    final resolvedUndercover = (undercoverCount ?? defaultUndercover).clamp(
      1,
      maxUndercover,
    );

    final roles = <RoleType>[
      ...List.filled(resolvedUndercover, RoleType.undercover),
      ...List.filled(resolvedMrWhite, RoleType.mrWhite),
    ];
    while (roles.length < count) {
      roles.add(RoleType.civilian);
    }
    roles.shuffle(rng);

    return List.generate(count, (i) {
      final cleanName = playerNames[i].trim();
      final role = roles[i];
      final secretWord = switch (role) {
        RoleType.civilian => pair.civilian,
        RoleType.undercover => pair.undercover,
        RoleType.mrWhite => null,
      };
      return Player(
        id: 'p_${i}_${cleanName.hashCode}',
        name: cleanName,
        role: role,
        secretWord: secretWord,
      );
    });
  }

  @override
  VoteResult tallyVotes({
    required List<Player> alivePlayers,
    required Map<String, String> voterToTargetId,
  }) {
    final aliveIds = alivePlayers.map((p) => p.id).toSet();
    final tally = <String, int>{for (final p in alivePlayers) p.id: 0};

    voterToTargetId.forEach((voterId, targetId) {
      if (voterId != targetId &&
          aliveIds.contains(voterId) &&
          aliveIds.contains(targetId)) {
        tally[targetId] = (tally[targetId] ?? 0) + 1;
      }
    });

    final maxVotes = tally.values.isEmpty
        ? 0
        : tally.values.reduce((a, b) => a > b ? a : b);

    if (maxVotes == 0) {
      return VoteResult(outcome: VoteOutcomeType.tieSkip, tally: tally);
    }

    final topIds = tally.entries
        .where((e) => e.value == maxVotes)
        .map((e) => e.key)
        .toList();

    if (topIds.length > 1) {
      return VoteResult(
        outcome: VoteOutcomeType.tieSkip,
        tiedPlayerIds: topIds,
        tally: tally,
      );
    }

    return VoteResult(
      outcome: VoteOutcomeType.eliminated,
      targetPlayerId: topIds.first,
      tally: tally,
    );
  }

  @override
  RoleType? evaluateWinner(List<Player> players) {
    final alive = players.where((p) => p.isAlive).toList();
    final aliveCivilians = alive
        .where((p) => p.role == RoleType.civilian)
        .length;
    final aliveUndercovers = alive
        .where((p) => p.role == RoleType.undercover)
        .length;
    final aliveMrWhites = alive.where((p) => p.role == RoleType.mrWhite).length;

    if (aliveUndercovers == 0 && aliveMrWhites == 0) {
      return RoleType.civilian;
    }
    if (aliveUndercovers >= aliveCivilians && aliveUndercovers > 0) {
      return RoleType.undercover;
    }
    if (aliveCivilians == 0 && aliveMrWhites > 0) {
      return RoleType.mrWhite;
    }
    // Edge case: hanya 1 pemain tersisa di arena (tidak bisa melanjutkan diskusi/voting).
    if (alive.length <= 1) {
      if (aliveUndercovers > 0) return RoleType.undercover;
      if (aliveMrWhites > 0) return RoleType.mrWhite;
      return RoleType.civilian;
    }
    return null;
  }
}
