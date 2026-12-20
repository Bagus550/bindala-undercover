import 'dart:math';

import '../entities/player.dart';
import '../entities/role_type.dart';
import '../entities/vote_result.dart';
import '../entities/word_pair.dart';

abstract interface class GameModeRule {
  String get modeId;

  List<Player> assignRoles({
    required List<String> playerNames,
    required WordPair pair,
    required bool includeMrWhite,
    int? undercoverCount,
    int? mrWhiteCount,
    Random? random,
  });

  VoteResult tallyVotes({
    required List<Player> alivePlayers,
    required Map<String, String> voterToTargetId,
  });

  RoleType? evaluateWinner(List<Player> players);
}
