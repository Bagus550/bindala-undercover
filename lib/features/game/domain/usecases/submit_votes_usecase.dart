import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/player.dart';
import '../entities/vote_result.dart';
import '../rules/game_mode_rule.dart';

class SubmitVotesParams {
  final List<Player> players;
  final Map<String, String> voterToTargetId;
  final GameModeRule rule;

  const SubmitVotesParams({
    required this.players,
    required this.voterToTargetId,
    required this.rule,
  });
}

class SubmitVotesUseCase implements UseCase<VoteResult, SubmitVotesParams> {
  const SubmitVotesUseCase();

  @override
  Future<Result<VoteResult>> call(SubmitVotesParams params) async {
    final alivePlayers = params.players.where((p) => p.isAlive).toList();

    if (alivePlayers.length < 2) {
      return const FailureResult(
        GameRuleFailure('Pemain hidup tidak cukup untuk melakukan voting.'),
      );
    }

    if (params.voterToTargetId.isEmpty) {
      return const FailureResult(
        InvalidInputFailure('Belum ada suara yang dikirim.'),
      );
    }

    final result = params.rule.tallyVotes(
      alivePlayers: alivePlayers,
      voterToTargetId: params.voterToTargetId,
    );

    return Success(result);
  }
}
