import 'dart:math';

import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/player.dart';
import '../entities/word_pair.dart';
import '../repositories/word_repository.dart';
import '../rules/game_mode_rule.dart';

class StartGameParams {
  final List<String> playerNames;
  final bool includeMrWhite;
  final int? undercoverCount;
  final int? mrWhiteCount;
  final String? category;
  final Set<String> usedPairIds;
  final GameModeRule rule;
  final String assetPath;
  final Random? random;

  const StartGameParams({
    required this.playerNames,
    required this.includeMrWhite,
    this.undercoverCount,
    this.mrWhiteCount,
    this.category,
    required this.usedPairIds,
    required this.rule,
    this.assetPath = 'assets/words/classic_id.json',
    this.random,
  });
}

class StartGameSession {
  final List<Player> players;
  final WordPair wordPair;

  const StartGameSession({required this.players, required this.wordPair});
}

class StartGameUseCase implements UseCase<StartGameSession, StartGameParams> {
  final WordRepository wordRepository;

  const StartGameUseCase(this.wordRepository);

  @override
  Future<Result<StartGameSession>> call(StartGameParams params) async {
    final cleanedNames = params.playerNames
        .map((name) => name.trim())
        .where((name) => name.isNotEmpty)
        .toList();

    if (cleanedNames.length < 3) {
      return const FailureResult(
        InvalidInputFailure('Minimal 3 pemain untuk memulai permainan.'),
      );
    }

    final pairResult = await wordRepository.pickNextPair(
      usedPairIds: params.usedPairIds,
      assetPath: params.assetPath,
      category: params.category,
    );

    return switch (pairResult) {
      FailureResult(:final failure) => FailureResult(failure),
      Success(:final data) => Success(
        StartGameSession(
          players: params.rule.assignRoles(
            playerNames: cleanedNames,
            pair: data,
            includeMrWhite: params.includeMrWhite,
            undercoverCount: params.undercoverCount,
            mrWhiteCount: params.mrWhiteCount,
            random: params.random,
          ),
          wordPair: data,
        ),
      ),
    };
  }
}
