import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/player.dart';
import '../entities/role_type.dart';
import '../rules/game_mode_rule.dart';

class EliminatePlayerParams {
  final List<Player> players;
  final String targetPlayerId;
  final GameModeRule rule;

  const EliminatePlayerParams({
    required this.players,
    required this.targetPlayerId,
    required this.rule,
  });
}

class EliminationOutcome {
  final List<Player> updatedPlayers;
  final Player eliminatedPlayer;
  final bool requiresMrWhiteGuess;
  final RoleType? winner;

  const EliminationOutcome({
    required this.updatedPlayers,
    required this.eliminatedPlayer,
    required this.requiresMrWhiteGuess,
    required this.winner,
  });
}

class EliminatePlayerUseCase
    implements UseCase<EliminationOutcome, EliminatePlayerParams> {
  const EliminatePlayerUseCase();

  @override
  Future<Result<EliminationOutcome>> call(EliminatePlayerParams params) async {
    final targetIndex = params.players.indexWhere(
      (p) => p.id == params.targetPlayerId,
    );

    if (targetIndex == -1) {
      return const FailureResult(
        InvalidInputFailure('Pemain target eliminasi tidak ditemukan.'),
      );
    }

    final targetPlayer = params.players[targetIndex];
    if (!targetPlayer.isAlive) {
      return const FailureResult(
        GameRuleFailure('Pemain tersebut sudah tereliminasi.'),
      );
    }

    final eliminatedPlayer = targetPlayer.copyWith(isAlive: false);
    final updatedPlayers = [
      for (var i = 0; i < params.players.length; i++)
        if (i == targetIndex) eliminatedPlayer else params.players[i],
    ];

    final requiresMrWhiteGuess = eliminatedPlayer.role == RoleType.mrWhite;
    final winner = requiresMrWhiteGuess
        ? null
        : params.rule.evaluateWinner(updatedPlayers);

    return Success(
      EliminationOutcome(
        updatedPlayers: updatedPlayers,
        eliminatedPlayer: eliminatedPlayer,
        requiresMrWhiteGuess: requiresMrWhiteGuess,
        winner: winner,
      ),
    );
  }
}
