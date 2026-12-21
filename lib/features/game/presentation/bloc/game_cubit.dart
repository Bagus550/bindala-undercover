import 'dart:math';

import 'package:bindala_undercover/features/game/domain/repositories/word_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/usecase/usecase.dart';
import '../../data/datasources/game_settings_storage.dart';
import '../../domain/entities/role_type.dart';
import '../../domain/entities/round_phase.dart';
import '../../domain/entities/vote_result.dart';
import '../../domain/rules/classic_mode_rule.dart';
import '../../domain/rules/game_mode_rule.dart';
import '../../domain/usecases/eliminate_player_usecase.dart';
import '../../domain/usecases/resolve_mr_white_guess_usecase.dart';
import '../../domain/usecases/start_game_usecase.dart';
import '../../domain/usecases/submit_votes_usecase.dart';
import 'game_state.dart';

class GameCubit extends Cubit<GameState> {
  final StartGameUseCase startGameUseCase;
  final SubmitVotesUseCase submitVotesUseCase;
  final EliminatePlayerUseCase eliminatePlayerUseCase;
  final ResolveMrWhiteGuessUseCase resolveMrWhiteGuessUseCase;
  final GameModeRule rule;
  final String assetPath;
  final Random? random;
  final WordRepository wordRepository;
  final GameSettingsStorage settingsStorage;

  GameCubit({
    required this.startGameUseCase,
    required this.wordRepository,
    this.submitVotesUseCase = const SubmitVotesUseCase(),
    this.eliminatePlayerUseCase = const EliminatePlayerUseCase(),
    this.resolveMrWhiteGuessUseCase = const ResolveMrWhiteGuessUseCase(),
    GameSettingsStorage? settingsStorage,
    GameModeRule? rule,
    this.assetPath = 'assets/words/classic_id.json',
    this.random,
  }) : settingsStorage = settingsStorage ?? GameSettingsStorage(),
       rule = rule ?? ClassicModeRule(),
       super(const GameState()) {
    _initializeSettingsAndCategories();
  }

  Future<void> _initializeSettingsAndCategories() async {
    final saved = await settingsStorage.load();
    final savedCategory = saved?.selectedCategory;

    if (saved != null) {
      emit(
        state.copyWith(
          playerCount: saved.playerCount,
          undercoverCount: saved.undercoverCount,
          mrWhiteCount: saved.mrWhiteCount,
          includeMrWhite: saved.mrWhiteCount > 0,
          useTimer: saved.useTimer,
          selectedCategory:
              (savedCategory != null && savedCategory.trim().isNotEmpty)
              ? savedCategory
              : state.selectedCategory,
        ),
      );
    }

    await loadCategories();
  }

  Future<void> _persistSettings() {
    return settingsStorage.save(
      SavedGameSettings(
        playerCount: state.playerCount,
        undercoverCount: state.undercoverCount,
        mrWhiteCount: state.mrWhiteCount,
        useTimer: state.useTimer,
        selectedCategory: state.selectedCategory,
      ),
    );
  }

  Future<void> loadCategories() async {
    final result = await wordRepository.getCategories(assetPath: assetPath);
    if (result case Success(:final data) when data.isNotEmpty) {
      final nextCategory = data.contains(state.selectedCategory)
          ? state.selectedCategory
          : data.first;

      emit(
        state.copyWith(
          availableCategories: data,
          selectedCategory: nextCategory,
        ),
      );
    }
  }

  void setUseTimer(bool value) {
    emit(state.copyWith(useTimer: value, clearError: true));
    _persistSettings();
  }

  void toggleIncludeMrWhite(bool value) {
    emit(
      state.copyWith(
        includeMrWhite: value,
        mrWhiteCount: value
            ? (state.mrWhiteCount == 0 ? 1 : state.mrWhiteCount)
            : 0,
        clearError: true,
      ),
    );
    _persistSettings();
  }

  void selectCategory(String category) {
    emit(state.copyWith(selectedCategory: category, clearError: true));
    _persistSettings();
  }

  void setPlayerCount(int count) {
    final safePlayerCount = count.clamp(3, 12);
    final maxInfiltrators = safePlayerCount - 1;
    var nextUndercover = state.undercoverCount.clamp(1, maxInfiltrators);
    var nextMrWhite = state.mrWhiteCount;

    if (nextUndercover + nextMrWhite > maxInfiltrators) {
      nextMrWhite = (maxInfiltrators - nextUndercover).clamp(0, 3);
    }

    emit(
      state.copyWith(
        playerCount: safePlayerCount,
        undercoverCount: nextUndercover,
        mrWhiteCount: nextMrWhite,
        includeMrWhite: nextMrWhite > 0,
        clearError: true,
      ),
    );
    _persistSettings();
  }

  void goToPlayerSetup() {
    emit(state.copyWith(phase: RoundPhase.playerSetup, clearError: true));
  }

  void setUndercoverCount(int count) {
    emit(state.copyWith(undercoverCount: count.clamp(1, 5), clearError: true));
    _persistSettings();
  }

  void setMrWhiteCount(int count) {
    final safeCount = count.clamp(0, 3);
    emit(
      state.copyWith(
        mrWhiteCount: safeCount,
        includeMrWhite: safeCount > 0,
        clearError: true,
      ),
    );
    _persistSettings();
  }

  Future<void> startGame(
    List<String> playerNames, {
    List<PlayerProfileInput>? playerProfiles,
  }) async {
    emit(state.copyWith(isLoading: true, clearError: true));

    final result = await startGameUseCase(
      StartGameParams(
        playerNames: playerNames,
        playerProfiles: playerProfiles,
        includeMrWhite: state.includeMrWhite,
        undercoverCount: state.undercoverCount,
        mrWhiteCount: state.mrWhiteCount,
        category: state.selectedCategory,
        usedPairIds: state.usedPairIds,
        rule: rule,
        assetPath: assetPath,
        random: random,
      ),
    );

    switch (result) {
      case FailureResult(:final failure):
        emit(state.copyWith(isLoading: false, errorMessage: failure.message));
      case Success(:final data):
        final updatedUsedIds = {...state.usedPairIds, data.wordPair.id};
        emit(
          state.copyWith(
            phase: RoundPhase.reveal,
            players: data.players,
            activeWordPair: data.wordPair,
            usedPairIds: updatedUsedIds,
            roundNumber: 1,
            revealIndex: 0,
            isCurrentRoleRevealed: false,
            votes: const {},
            clearLastVoteResult: true,
            clearLastEliminatedPlayer: true,
            clearPendingMrWhite: true,
            clearWinner: true,
            isLoading: false,
            clearError: true,
          ),
        );
    }
  }

  void setCurrentRoleRevealed(bool revealed) {
    emit(state.copyWith(isCurrentRoleRevealed: revealed));
  }

  void nextRevealPlayer() {
    if (state.phase != RoundPhase.reveal) return;

    final nextIndex = state.revealIndex + 1;
    if (nextIndex < state.players.length) {
      emit(
        state.copyWith(
          revealIndex: nextIndex,
          isCurrentRoleRevealed: false,
          clearError: true,
        ),
      );
    } else {
      emit(
        state.copyWith(
          phase: RoundPhase.discussion,
          isCurrentRoleRevealed: false,
          clearError: true,
        ),
      );
    }
  }

  void startVoting() {
    if (state.phase != RoundPhase.discussion) return;
    emit(
      state.copyWith(
        phase: RoundPhase.voting,
        votes: const {},
        clearLastVoteResult: true,
        clearError: true,
      ),
    );
  }

  void castVote({required String voterId, required String targetId}) {
    final nextVotes = {...state.votes, voterId: targetId};
    emit(state.copyWith(votes: nextVotes, clearError: true));
  }

  void skipVotingTie() {
    emit(
      state.copyWith(
        phase: RoundPhase.discussion,
        lastVoteResult: const VoteResult(outcome: VoteOutcomeType.tieSkip),
        votes: const {},
        roundNumber: state.roundNumber + 1,
        clearError: true,
      ),
    );
  }

  Future<void> eliminatePlayerDirectly(String targetPlayerId) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    await _eliminateTarget(
      targetPlayerId,
      VoteResult(
        outcome: VoteOutcomeType.eliminated,
        targetPlayerId: targetPlayerId,
      ),
    );
  }

  Future<void> submitVotes() async {
    emit(state.copyWith(isLoading: true, clearError: true));

    final voteResult = await submitVotesUseCase(
      SubmitVotesParams(
        players: state.players,
        voterToTargetId: state.votes,
        rule: rule,
      ),
    );

    switch (voteResult) {
      case FailureResult(:final failure):
        emit(state.copyWith(isLoading: false, errorMessage: failure.message));
      case Success(:final data):
        if (data.outcome == VoteOutcomeType.tieSkip ||
            data.targetPlayerId == null) {
          emit(
            state.copyWith(
              phase: RoundPhase.discussion,
              lastVoteResult: data,
              votes: const {},
              roundNumber: state.roundNumber + 1,
              isLoading: false,
            ),
          );
          return;
        }
        await _eliminateTarget(data.targetPlayerId!, data);
    }
  }

  Future<void> _eliminateTarget(
    String targetPlayerId,
    VoteResult voteResult,
  ) async {
    final elimResult = await eliminatePlayerUseCase(
      EliminatePlayerParams(
        players: state.players,
        targetPlayerId: targetPlayerId,
        rule: rule,
      ),
    );

    switch (elimResult) {
      case FailureResult(:final failure):
        emit(state.copyWith(isLoading: false, errorMessage: failure.message));
      case Success(:final data):
        emit(
          state.copyWith(
            phase: RoundPhase.eliminationReveal,
            players: data.updatedPlayers,
            lastVoteResult: voteResult,
            lastEliminatedPlayer: data.eliminatedPlayer,
            pendingMrWhitePlayerId: data.requiresMrWhiteGuess
                ? data.eliminatedPlayer.id
                : null,
            clearPendingMrWhite: !data.requiresMrWhiteGuess,
            winner: data.winner,
            clearWinner: data.winner == null,
            votes: const {},
            isLoading: false,
            clearError: true,
          ),
        );
    }
  }

  void completeEliminationReveal() {
    if (state.phase != RoundPhase.eliminationReveal) return;

    if (state.pendingMrWhitePlayerId != null) {
      emit(state.copyWith(phase: RoundPhase.mrWhiteGuess, clearError: true));
      return;
    }

    if (state.winner != null) {
      emit(state.copyWith(phase: RoundPhase.gameOver, clearError: true));
      return;
    }

    emit(
      state.copyWith(
        phase: RoundPhase.discussion,
        roundNumber: state.roundNumber + 1,
        clearError: true,
      ),
    );
  }

  Future<void> submitMrWhiteGuess(String guess) async {
    final mrWhiteId = state.pendingMrWhitePlayerId;
    final civilianWord = state.activeWordPair?.civilian;

    if (mrWhiteId == null || civilianWord == null) {
      emit(
        state.copyWith(errorMessage: 'Data tebakan Mr. White tidak tersedia.'),
      );
      return;
    }

    emit(state.copyWith(isLoading: true, clearError: true));

    final guessResult = await resolveMrWhiteGuessUseCase(
      ResolveMrWhiteGuessParams(
        players: state.players,
        mrWhitePlayerId: mrWhiteId,
        guess: guess,
        civilianWord: civilianWord,
        rule: rule,
      ),
    );

    switch (guessResult) {
      case FailureResult(:final failure):
        emit(state.copyWith(isLoading: false, errorMessage: failure.message));
      case Success(:final data):
        if (data.isCorrect || data.winner != null) {
          emit(
            state.copyWith(
              phase: RoundPhase.gameOver,
              winner: data.winner ?? RoleType.mrWhite,
              clearPendingMrWhite: true,
              isLoading: false,
            ),
          );
          return;
        }

        emit(
          state.copyWith(
            phase: RoundPhase.discussion,
            votes: const {},
            roundNumber: state.roundNumber + 1,
            clearPendingMrWhite: true,
            isLoading: false,
          ),
        );
    }
  }

  Future<void> rematchSamePlayers() async {
    final profiles = state.players
        .map(
          (p) => PlayerProfileInput(
            name: p.name,
            avatarEmoji: p.avatarEmoji,
            avatarColorValue: p.avatarColorValue,
          ),
        )
        .toList();
    if (profiles.length < 3) {
      returnToLobby();
      return;
    }
    await startGame(
      profiles.map((p) => p.name).toList(),
      playerProfiles: profiles,
    );
  }

  void returnToLobby() {
    emit(
      GameState(
        phase: RoundPhase.lobby,
        includeMrWhite: state.includeMrWhite,
        selectedCategory: state.selectedCategory,
        availableCategories: state.availableCategories,
        undercoverCount: state.undercoverCount,
        mrWhiteCount: state.mrWhiteCount,
        playerCount: state.playerCount,
        usedPairIds: state.usedPairIds,
        useTimer: state.useTimer,
      ),
    );
  }
}
