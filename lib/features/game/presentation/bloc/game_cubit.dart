import 'dart:async';
import 'dart:math';

import 'package:bindala_undercover/features/game/domain/entities/player.dart';
import 'package:bindala_undercover/features/game/domain/entities/player_session_models.dart';
import 'package:bindala_undercover/features/game/domain/repositories/game_session_repository.dart';
import 'package:bindala_undercover/features/game/domain/repositories/word_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/server_config.dart';
import '../../../../core/usecase/usecase.dart';
import '../../data/datasources/game_settings_storage.dart';
import '../../data/datasources/online_game_session.dart';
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
  final bool enableLocalPersistence;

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
    this.enableLocalPersistence = true,
  }) : settingsStorage = settingsStorage ?? GameSettingsStorage(),
       rule = rule ?? ClassicModeRule(),
       super(const GameState()) {
    _initializeSettingsAndCategories();
  }

  String? _privateRoomCode;
  String? _privatePlayerId;
  RoleType? _privateRole;
  String? _privateSecretWord;

  GameSessionTransport? _onlineTransport;
  bool _ownsOnlineTransport = false;
  bool _localRevealAckSent = false;

  StreamSubscription<RoomSnapshotDto>? _snapshotSub;
  StreamSubscription<PrivatePlayerSecret>? _privateRoleSub;
  StreamSubscription<ConnectionStatus>? _connSub;
  StreamSubscription<String>? _errorSub;

  void bindOnlineSession(
    GameSessionTransport transport, {
    required String localPlayerId,
    String? roomCode,
    bool ownsTransport = false,
  }) {
    _snapshotSub?.cancel();
    _privateRoleSub?.cancel();
    _connSub?.cancel();
    _errorSub?.cancel();

    _onlineTransport = transport;
    _ownsOnlineTransport = ownsTransport;

    if (roomCode != null) {
      final normalized = roomCode.toUpperCase();
      if (_privateRoomCode != normalized) {
        clearPrivateRole();
        _privateRoomCode = normalized;
      }
    }
    _privatePlayerId = localPlayerId;
    _localRevealAckSent = false;

    _connSub = transport.connectionStatus.listen((status) {
      emit(state.copyWith(connectionStatus: status));
    });

    _errorSub = transport.errors.listen((message) {
      emit(state.copyWith(errorMessage: message, isLoading: false));
    });

    _privateRoleSub = transport.privateRoles.listen(applyPrivateRole);

    _snapshotSub = transport.snapshots.listen((dto) {
      applyRoomSnapshot(dto, localPlayerId: localPlayerId);
    });
  }

  Future<bool> createOnlineRoom({
    required String playerName,
    String? avatarEmoji,
    int? avatarColorValue,
    String? serverUrl,
  }) async {
    final trimmedName = playerName.trim();
    if (trimmedName.isEmpty) {
      emit(state.copyWith(errorMessage: 'Nama pemain tidak boleh kosong.'));
      return false;
    }

    emit(state.copyWith(isLoading: true, clearError: true));
    await _disposeOnlineTransport();

    final resolvedUrl = ServerConfig.normalizeUrl(
      serverUrl ?? await ServerConfig.loadUrl(),
    );
    await ServerConfig.saveUrl(resolvedUrl);

    final transport = OnlineGameSession(serverUrl: resolvedUrl);
    try {
      final tempSub = transport.connectionStatus.listen((status) {
        emit(state.copyWith(connectionStatus: status));
      });
      final cred = await transport.createRoom(
        playerName: trimmedName,
        avatarEmoji: avatarEmoji,
        avatarColorValue: avatarColorValue,
        settings: RoomSettingsPayload(
          playerCount: state.playerCount,
          undercoverCount: state.undercoverCount,
          mrWhiteCount: state.mrWhiteCount,
          category: state.selectedCategory,
          useTimer: state.useTimer,
        ),
      );
      await tempSub.cancel();
      bindOnlineSession(
        transport,
        localPlayerId: cred.playerId,
        roomCode: cred.roomCode,
        ownsTransport: true,
      );
      emit(
        state.copyWith(
          roomCode: cred.roomCode,
          localPlayerId: cred.playerId,
          hostId: cred.playerId,
          connectionStatus: ConnectionStatus.connected,
          isLoading: false,
          clearError: true,
        ),
      );
      return true;
    } catch (e) {
      await transport.dispose();
      emit(
        state.copyWith(
          isLoading: false,
          connectionStatus: ConnectionStatus.disconnected,
          errorMessage: 'Gagal membuat room: $e',
        ),
      );
      return false;
    }
  }

  Future<bool> joinOnlineRoom({
    required String roomCode,
    required String playerName,
    String? avatarEmoji,
    int? avatarColorValue,
    String? serverUrl,
  }) async {
    final cleanCode = roomCode.trim().toUpperCase();
    final trimmedName = playerName.trim();
    if (cleanCode.length < 4) {
      emit(state.copyWith(errorMessage: 'Masukkan kode room yang valid.'));
      return false;
    }
    if (trimmedName.isEmpty) {
      emit(state.copyWith(errorMessage: 'Nama pemain tidak boleh kosong.'));
      return false;
    }

    emit(state.copyWith(isLoading: true, clearError: true));
    await _disposeOnlineTransport();

    final resolvedUrl = ServerConfig.normalizeUrl(
      serverUrl ?? await ServerConfig.loadUrl(),
    );
    await ServerConfig.saveUrl(resolvedUrl);

    final transport = OnlineGameSession(serverUrl: resolvedUrl);
    try {
      final tempSub = transport.connectionStatus.listen((status) {
        emit(state.copyWith(connectionStatus: status));
      });
      final cred = await transport.joinRoom(
        roomCode: cleanCode,
        playerName: trimmedName,
        avatarEmoji: avatarEmoji,
        avatarColorValue: avatarColorValue,
      );
      await tempSub.cancel();
      bindOnlineSession(
        transport,
        localPlayerId: cred.playerId,
        roomCode: cred.roomCode,
        ownsTransport: true,
      );
      emit(
        state.copyWith(
          roomCode: cred.roomCode,
          localPlayerId: cred.playerId,
          connectionStatus: ConnectionStatus.connected,
          isLoading: false,
          clearError: true,
        ),
      );
      return true;
    } catch (e) {
      await transport.dispose();
      emit(
        state.copyWith(
          isLoading: false,
          connectionStatus: ConnectionStatus.disconnected,
          errorMessage: 'Gagal gabung room: $e',
        ),
      );
      return false;
    }
  }

  Future<void> startOnlineGame() async {
    final transport = _onlineTransport;
    final roomCode = state.roomCode;
    if (transport == null || roomCode == null) return;
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      await transport.startGame(roomCode);
    } catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: 'Gagal memulai permainan online: $e',
        ),
      );
    }
  }

  Future<void> leaveOnlineRoom() async {
    final transport = _onlineTransport;
    final roomCode = state.roomCode;
    if (transport != null && roomCode != null) {
      try {
        await transport.leaveRoom(roomCode);
      } catch (_) {}
    }
    await _disposeOnlineTransport();
    clearPrivateRole();
    _localRevealAckSent = false;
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

  Future<void> _disposeOnlineTransport() async {
    await _snapshotSub?.cancel();
    await _privateRoleSub?.cancel();
    await _connSub?.cancel();
    await _errorSub?.cancel();
    _snapshotSub = null;
    _privateRoleSub = null;
    _connSub = null;
    _errorSub = null;
    if (_ownsOnlineTransport && _onlineTransport != null) {
      await _onlineTransport!.dispose();
    }
    _onlineTransport = null;
    _ownsOnlineTransport = false;
  }

  void applyPrivateRole(PrivatePlayerSecret secret) {
    final normalizedRoom = secret.roomCode.toUpperCase();
    final expectedPlayerId = _privatePlayerId ?? state.localPlayerId;

    if (expectedPlayerId != null && secret.playerId != expectedPlayerId) {
      return;
    }

    _privateRoomCode = normalizedRoom;
    _privatePlayerId = secret.playerId;
    _privateRole = secret.role;
    _privateSecretWord = secret.secretWord;

    if (state.players.isEmpty) return;

    final updatedPlayers = state.players.map((p) {
      if (p.id != secret.playerId) return p;
      return p.copyWith(
        role: secret.role ?? p.role,
        secretWord: secret.secretWord,
      );
    }).toList();

    emit(state.copyWith(players: updatedPlayers));
  }

  void applyRoomSnapshot(RoomSnapshotDto dto, {required String localPlayerId}) {
    final normalizedRoom = dto.roomCode.toUpperCase();

    // Jika pindah room atau ronde baru di-reset ke lobby, bersihkan rahasia lama.
    if (_privateRoomCode != normalizedRoom || dto.phase == RoundPhase.lobby) {
      _privateRoomCode = normalizedRoom;
      _privateRole = null;
      _privateSecretWord = null;
    }
    _privatePlayerId = localPlayerId;

    // Pertahankan role/secretWord lama jika snapshot tiba sebelum private_role terbaru.
    final previousById = {for (final p in state.players) p.id: p};

    final mappedPlayers = dto.players.map((member) {
      final prev = previousById[member.id];
      final isLocal = member.id == localPlayerId;

      final role = isLocal
          ? (_privateRole ?? prev?.role ?? RoleType.civilian)
          : RoleType
                .civilian; // Placeholder non-rahasia untuk pemain lain di UI.

      final secretWord = isLocal ? _privateSecretWord : null;

      return Player(
        id: member.id,
        name: member.name,
        role: role,
        secretWord: secretWord,
        isAlive: member.isAlive,
        avatarEmoji: member.avatarEmoji,
        avatarColorValue: member.avatarColorValue,
      );
    }).toList();

    final eliminatedPlayer = dto.lastEliminatedPlayerId == null
        ? null
        : mappedPlayers.cast<Player?>().firstWhere(
            (p) => p?.id == dto.lastEliminatedPlayerId,
            orElse: () => previousById[dto.lastEliminatedPlayerId],
          );

    final revealIdx = mappedPlayers.indexWhere((p) => p.id == localPlayerId);
    final enteringReveal =
        dto.phase == RoundPhase.reveal && state.phase != RoundPhase.reveal;
    if (enteringReveal) {
      _localRevealAckSent = false;
    }

    final connectedMap = {
      for (final member in dto.players) member.id: member.isConnected,
    };

    emit(
      state.copyWith(
        phase: dto.phase,
        players: mappedPlayers,
        clearActiveWordPair: true,
        roomCode: normalizedRoom,
        localPlayerId: localPlayerId,
        hostId: dto.hostId,
        submittedVoterIds: dto.submittedVoterIds,
        playerConnectedById: connectedMap,
        playerCount: dto.settings.playerCount,
        undercoverCount: dto.settings.undercoverCount,
        mrWhiteCount: dto.settings.mrWhiteCount,
        includeMrWhite: dto.settings.mrWhiteCount > 0,
        selectedCategory: dto.settings.category,
        useTimer: dto.settings.useTimer,
        roundNumber: dto.roundNumber,
        revealIndex: revealIdx >= 0 ? revealIdx : 0,
        isCurrentRoleRevealed: enteringReveal
            ? false
            : state.isCurrentRoleRevealed,
        votes: dto.votes,
        lastVoteResult: dto.lastVoteResult,
        clearLastVoteResult: dto.lastVoteResult == null,
        lastEliminatedPlayer: eliminatedPlayer,
        clearLastEliminatedPlayer: eliminatedPlayer == null,
        pendingMrWhitePlayerId: dto.pendingMrWhitePlayerId,
        clearPendingMrWhite: dto.pendingMrWhitePlayerId == null,
        winner: dto.winner,
        clearWinner: dto.winner == null,
        phaseEndsAtEpochMs: dto.phaseEndsAtEpochMs,
        clearPhaseEndsAtEpochMs: dto.phaseEndsAtEpochMs == null,
        isLoading: false,
        clearError: true,
      ),
    );
  }

  void clearPrivateRole() {
    _privateRoomCode = null;
    _privateRole = null;
    _privateSecretWord = null;
  }

  bool get hasLocalRevealAckSent => _localRevealAckSent;

  @override
  Future<void> close() async {
    await _disposeOnlineTransport();
    return super.close();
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
    if (!enableLocalPersistence) return Future.value();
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
      final nextCategory =
          !enableLocalPersistence || data.contains(state.selectedCategory)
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

    if (state.isOnline) {
      final transport = _onlineTransport;
      final roomCode = state.roomCode;
      if (transport == null || roomCode == null || _localRevealAckSent) return;
      _localRevealAckSent = true;
      emit(state.copyWith(isLoading: true, clearError: true));
      transport.advanceReveal(roomCode).catchError((Object e) {
        _localRevealAckSent = false;
        emit(
          state.copyWith(
            isLoading: false,
            errorMessage: 'Gagal konfirmasi kartu: $e',
          ),
        );
      });
      return;
    }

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

    if (state.isOnline) {
      final transport = _onlineTransport;
      final roomCode = state.roomCode;
      if (transport == null || roomCode == null) return;
      if (!state.isHost) {
        emit(
          state.copyWith(errorMessage: 'Hanya host yang bisa memulai voting.'),
        );
        return;
      }
      transport.startVoting(roomCode).catchError((Object e) {
        emit(state.copyWith(errorMessage: 'Gagal memulai voting: $e'));
      });
      return;
    }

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
    if (state.isOnline) {
      final transport = _onlineTransport;
      final roomCode = state.roomCode;
      if (transport == null || roomCode == null) return;
      emit(state.copyWith(isLoading: true, clearError: true));
      try {
        await transport.submitVote(
          roomCode: roomCode,
          targetPlayerId: targetPlayerId,
        );
      } catch (e) {
        emit(
          state.copyWith(
            isLoading: false,
            errorMessage: 'Gagal mengirim vote: $e',
          ),
        );
      }
      return;
    }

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
    if (state.isOnline) {
      final transport = _onlineTransport;
      final roomCode = state.roomCode;
      if (transport == null || roomCode == null) return;
      emit(state.copyWith(isLoading: true, clearError: true));
      try {
        await transport.submitMrWhiteGuess(roomCode: roomCode, guess: guess);
      } catch (e) {
        emit(
          state.copyWith(
            isLoading: false,
            errorMessage: 'Gagal mengirim tebakan: $e',
          ),
        );
      }
      return;
    }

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
    if (state.isOnline) {
      final transport = _onlineTransport;
      final roomCode = state.roomCode;
      if (transport == null || roomCode == null) return;
      if (!state.isHost) {
        emit(
          state.copyWith(
            errorMessage: 'Hanya host yang bisa memulai ronde baru.',
          ),
        );
        return;
      }
      emit(state.copyWith(isLoading: true, clearError: true));
      try {
        await transport.rematch(roomCode);
      } catch (e) {
        emit(
          state.copyWith(
            isLoading: false,
            errorMessage: 'Gagal memulai ronde baru: $e',
          ),
        );
      }
      return;
    }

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
    if (state.isOnline) {
      leaveOnlineRoom();
      return;
    }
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
