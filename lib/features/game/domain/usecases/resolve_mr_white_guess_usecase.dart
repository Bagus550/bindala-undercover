import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/player.dart';
import '../entities/role_type.dart';
import '../rules/game_mode_rule.dart';

class ResolveMrWhiteGuessParams {
  final List<Player> players;
  final String mrWhitePlayerId;
  final String guess;
  final String civilianWord;
  final GameModeRule rule;

  const ResolveMrWhiteGuessParams({
    required this.players,
    required this.mrWhitePlayerId,
    required this.guess,
    required this.civilianWord,
    required this.rule,
  });
}

class MrWhiteGuessOutcome {
  final bool isCorrect;
  final RoleType? winner;

  const MrWhiteGuessOutcome({required this.isCorrect, required this.winner});
}

class ResolveMrWhiteGuessUseCase
    implements UseCase<MrWhiteGuessOutcome, ResolveMrWhiteGuessParams> {
  const ResolveMrWhiteGuessUseCase();

  @override
  Future<Result<MrWhiteGuessOutcome>> call(
    ResolveMrWhiteGuessParams params,
  ) async {
    final normalizedGuess = params.guess.trim().toLowerCase();
    if (normalizedGuess.isEmpty) {
      return const FailureResult(
        InvalidInputFailure('Tebakan kata Mr. White tidak boleh kosong.'),
      );
    }

    final mrWhiteIndex = params.players.indexWhere(
      (p) => p.id == params.mrWhitePlayerId,
    );
    if (mrWhiteIndex == -1) {
      return const FailureResult(
        InvalidInputFailure('Pemain Mr. White tidak ditemukan.'),
      );
    }

    final player = params.players[mrWhiteIndex];
    if (player.role != RoleType.mrWhite) {
      return const FailureResult(
        GameRuleFailure('Pemain tersebut bukan Mr. White.'),
      );
    }

    final normalizedTarget = params.civilianWord.trim().toLowerCase();
    final isCorrect = normalizedGuess == normalizedTarget;

    if (isCorrect) {
      return const Success(
        MrWhiteGuessOutcome(isCorrect: true, winner: RoleType.mrWhite),
      );
    }

    final winner = params.rule.evaluateWinner(params.players);
    return Success(MrWhiteGuessOutcome(isCorrect: false, winner: winner));
  }
}
