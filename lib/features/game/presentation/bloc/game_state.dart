import 'package:bindala_undercover/features/game/domain/entities/player_session_models.dart';

import '../../domain/entities/chat_message.dart';
import '../../domain/entities/leaderboard_entry.dart';
import '../../domain/entities/player.dart';
import '../../domain/entities/role_type.dart';
import '../../domain/entities/round_phase.dart';
import '../../domain/entities/vote_result.dart';
import '../../domain/entities/word_pair.dart';
import '../../domain/repositories/game_session_repository.dart';

class GameState {
  final RoundPhase phase;
  final List<Player> players;
  final WordPair? activeWordPair;
  final Set<String> usedPairIds;
  final bool includeMrWhite;
  final String selectedCategory;
  final int undercoverCount;
  final int mrWhiteCount;
  final int playerCount;
  final int roundNumber;
  final int revealIndex;
  final bool isCurrentRoleRevealed;
  final Map<String, String> votes;
  final VoteResult? lastVoteResult;
  final Player? lastEliminatedPlayer;
  final String? pendingMrWhitePlayerId;
  final RoleType? winner;
  final bool isLoading;
  final String? errorMessage;
  final String? noticeMessage;
  final String? lobbyRedirectReason;
  final RoleReassignmentNotice? roleReassignmentNotice;
  final bool useTimer;
  final List<String> availableCategories;
  final String? roomCode;
  final String? localPlayerId;
  final String? hostId;
  final Set<String> submittedVoterIds;
  final Set<String> votingReadyPlayerIds;
  final Set<String> lobbyReadyPlayerIds;
  final ConnectionStatus connectionStatus;
  final int? phaseEndsAtEpochMs;
  final Map<String, bool> playerConnectedById;
  final int totalRounds;
  final int completedMatches;
  final List<LeaderboardEntry> leaderboard;
  final List<ChatMessage> chatMessages;
  final String? currentSpeakerId;
  final int? turnEndsAtEpochMs;
  final bool turnsComplete;
  final List<String> turnOrder;

  const GameState({
    this.phase = RoundPhase.lobby,
    this.players = const [],
    this.activeWordPair,
    this.usedPairIds = const {},
    this.includeMrWhite = true,
    this.selectedCategory = 'Makanan & Minuman',
    this.undercoverCount = 1,
    this.mrWhiteCount = 1,
    this.playerCount = 4,
    this.roundNumber = 1,
    this.revealIndex = 0,
    this.isCurrentRoleRevealed = false,
    this.votes = const {},
    this.lastVoteResult,
    this.lastEliminatedPlayer,
    this.pendingMrWhitePlayerId,
    this.winner,
    this.isLoading = false,
    this.errorMessage,
    this.noticeMessage,
    this.lobbyRedirectReason,
    this.roleReassignmentNotice,
    this.useTimer = true,
    this.availableCategories = const [],
    this.roomCode,
    this.localPlayerId,
    this.hostId,
    this.submittedVoterIds = const {},
    this.votingReadyPlayerIds = const {},
    this.lobbyReadyPlayerIds = const {},
    this.connectionStatus = ConnectionStatus.disconnected,
    this.phaseEndsAtEpochMs,
    this.playerConnectedById = const {},
    this.totalRounds = 3,
    this.completedMatches = 0,
    this.leaderboard = const [],
    this.chatMessages = const [],
    this.currentSpeakerId,
    this.turnEndsAtEpochMs,
    this.turnsComplete = false,
    this.turnOrder = const [],
  });

  bool get isSeriesComplete => completedMatches >= totalRounds;

  int get currentMatchNumber => (completedMatches + 1).clamp(1, totalRounds);

  bool get isOnline => roomCode != null && roomCode!.isNotEmpty;

  bool get isHost =>
      !isOnline || (localPlayerId != null && localPlayerId == hostId);

  bool get hasLocalPlayerSubmittedVote =>
      localPlayerId != null && submittedVoterIds.contains(localPlayerId);

  bool get hasLocalPlayerPressedVoting =>
      localPlayerId != null && votingReadyPlayerIds.contains(localPlayerId);

  bool get hasLocalPlayerPressedReturnToLobby =>
      localPlayerId != null && lobbyReadyPlayerIds.contains(localPlayerId);

  bool isPlayerConnected(String playerId) =>
      playerConnectedById[playerId] ?? true;

  Player? get localPlayer {
    if (localPlayerId == null) return null;
    for (final p in players) {
      if (p.id == localPlayerId) return p;
    }
    return null;
  }

  List<Player> get alivePlayers => players.where((p) => p.isAlive).toList();

  Player? get currentRevealPlayer {
    if (revealIndex < 0 || revealIndex >= players.length) {
      return null;
    }
    return players[revealIndex];
  }

  GameState copyWith({
    RoundPhase? phase,
    List<Player>? players,
    WordPair? activeWordPair,
    bool clearActiveWordPair = false,
    Set<String>? usedPairIds,
    bool? includeMrWhite,
    String? selectedCategory,
    int? undercoverCount,
    int? mrWhiteCount,
    int? playerCount,
    int? roundNumber,
    int? revealIndex,
    bool? isCurrentRoleRevealed,
    Map<String, String>? votes,
    VoteResult? lastVoteResult,
    bool clearLastVoteResult = false,
    Player? lastEliminatedPlayer,
    bool clearLastEliminatedPlayer = false,
    String? pendingMrWhitePlayerId,
    bool clearPendingMrWhite = false,
    RoleType? winner,
    bool clearWinner = false,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    String? noticeMessage,
    bool clearNotice = false,
    String? lobbyRedirectReason,
    bool clearLobbyRedirectReason = false,
    RoleReassignmentNotice? roleReassignmentNotice,
    bool clearRoleReassignmentNotice = false,
    bool? useTimer,
    List<String>? availableCategories,
    String? roomCode,
    bool clearRoomCode = false,
    String? localPlayerId,
    bool clearLocalPlayerId = false,
    String? hostId,
    bool clearHostId = false,
    Set<String>? submittedVoterIds,
    Set<String>? votingReadyPlayerIds,
    Set<String>? lobbyReadyPlayerIds,
    ConnectionStatus? connectionStatus,
    int? phaseEndsAtEpochMs,
    bool clearPhaseEndsAtEpochMs = false,
    Map<String, bool>? playerConnectedById,
    int? totalRounds,
    int? completedMatches,
    List<LeaderboardEntry>? leaderboard,
    List<ChatMessage>? chatMessages,
    String? currentSpeakerId,
    bool clearCurrentSpeakerId = false,
    int? turnEndsAtEpochMs,
    bool clearTurnEndsAtEpochMs = false,
    bool? turnsComplete,
    List<String>? turnOrder,
  }) {
    return GameState(
      phase: phase ?? this.phase,
      players: players ?? this.players,
      activeWordPair: clearActiveWordPair
          ? null
          : (activeWordPair ?? this.activeWordPair),
      usedPairIds: usedPairIds ?? this.usedPairIds,
      includeMrWhite: includeMrWhite ?? this.includeMrWhite,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      undercoverCount: undercoverCount ?? this.undercoverCount,
      mrWhiteCount: mrWhiteCount ?? this.mrWhiteCount,
      playerCount: playerCount ?? this.playerCount,
      roundNumber: roundNumber ?? this.roundNumber,
      revealIndex: revealIndex ?? this.revealIndex,
      isCurrentRoleRevealed:
          isCurrentRoleRevealed ?? this.isCurrentRoleRevealed,
      votes: votes ?? this.votes,
      lastVoteResult: clearLastVoteResult
          ? null
          : (lastVoteResult ?? this.lastVoteResult),
      lastEliminatedPlayer: clearLastEliminatedPlayer
          ? null
          : (lastEliminatedPlayer ?? this.lastEliminatedPlayer),
      pendingMrWhitePlayerId: clearPendingMrWhite
          ? null
          : (pendingMrWhitePlayerId ?? this.pendingMrWhitePlayerId),
      winner: clearWinner ? null : (winner ?? this.winner),
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      noticeMessage: clearNotice ? null : (noticeMessage ?? this.noticeMessage),
      lobbyRedirectReason: clearLobbyRedirectReason
          ? null
          : (lobbyRedirectReason ?? this.lobbyRedirectReason),
      roleReassignmentNotice: clearRoleReassignmentNotice
          ? null
          : (roleReassignmentNotice ?? this.roleReassignmentNotice),
      useTimer: useTimer ?? this.useTimer,
      availableCategories: availableCategories ?? this.availableCategories,
      roomCode: clearRoomCode ? null : (roomCode ?? this.roomCode),
      localPlayerId: clearLocalPlayerId
          ? null
          : (localPlayerId ?? this.localPlayerId),
      hostId: clearHostId ? null : (hostId ?? this.hostId),
      submittedVoterIds: submittedVoterIds ?? this.submittedVoterIds,
      votingReadyPlayerIds: votingReadyPlayerIds ?? this.votingReadyPlayerIds,
      lobbyReadyPlayerIds: lobbyReadyPlayerIds ?? this.lobbyReadyPlayerIds,
      connectionStatus: connectionStatus ?? this.connectionStatus,
      phaseEndsAtEpochMs: clearPhaseEndsAtEpochMs
          ? null
          : (phaseEndsAtEpochMs ?? this.phaseEndsAtEpochMs),
      playerConnectedById: playerConnectedById ?? this.playerConnectedById,
      totalRounds: totalRounds ?? this.totalRounds,
      completedMatches: completedMatches ?? this.completedMatches,
      leaderboard: leaderboard ?? this.leaderboard,
      chatMessages: chatMessages ?? this.chatMessages,
      currentSpeakerId: clearCurrentSpeakerId
          ? null
          : (currentSpeakerId ?? this.currentSpeakerId),
      turnEndsAtEpochMs: clearTurnEndsAtEpochMs
          ? null
          : (turnEndsAtEpochMs ?? this.turnEndsAtEpochMs),
      turnsComplete: turnsComplete ?? this.turnsComplete,
      turnOrder: turnOrder ?? this.turnOrder,
    );
  }
}
