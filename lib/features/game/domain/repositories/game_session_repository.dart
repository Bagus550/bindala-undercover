import 'dart:async';

import 'package:bindala_undercover/features/game/domain/entities/leaderboard_entry.dart';

import '../../domain/entities/chat_message.dart';
import '../../domain/entities/player_session_models.dart';
import '../../domain/entities/role_type.dart';
import '../../domain/entities/round_phase.dart';
import '../../domain/entities/vote_result.dart';
import '../../domain/entities/word_pair.dart';

class RoomSettingsPayload {
  final int playerCount;
  final int undercoverCount;
  final int mrWhiteCount;
  final String category;
  final bool useTimer;
  final int totalRounds;
  final int completedMatches;
  final List<LeaderboardEntry> leaderboard;

  const RoomSettingsPayload({
    required this.playerCount,
    required this.undercoverCount,
    required this.mrWhiteCount,
    required this.category,
    required this.useTimer,
    this.totalRounds = 3,
    this.completedMatches = 0,
    this.leaderboard = const [],
  });

  Map<String, dynamic> toJson() => {
    'playerCount': playerCount,
    'undercoverCount': undercoverCount,
    'mrWhiteCount': mrWhiteCount,
    'category': category,
    'useTimer': useTimer,
    'totalRounds': totalRounds,
  };
}

class RoomSnapshotDto {
  final String roomCode;
  final int version;
  final RoundPhase phase;
  final int roundNumber;
  final String hostId;
  final RoomSettingsPayload settings;
  final List<PlayerIdentity> players;
  final Map<String, String>
  votes; // voterId -> targetId (hanya saat/setelah reveal)
  final Set<String> submittedVoterIds;
  final Set<String> votingReadyPlayerIds;
  final Set<String> lobbyReadyPlayerIds;
  final VoteResult? lastVoteResult;
  final String? lastEliminatedPlayerId;
  final String? pendingMrWhitePlayerId;
  final RoleType? winner;
  final int? phaseEndsAtEpochMs;
  final WordPair? activeWordPair;
  final String? currentSpeakerId;
  final int? turnEndsAtEpochMs;
  final bool turnsComplete;
  final List<String> turnOrder;
  final int completedMatches;
  final List<LeaderboardEntry> leaderboard;

  const RoomSnapshotDto({
    required this.roomCode,
    required this.version,
    required this.phase,
    required this.roundNumber,
    required this.hostId,
    required this.settings,
    required this.players,
    this.votes = const {},
    this.submittedVoterIds = const {},
    this.votingReadyPlayerIds = const {},
    this.lobbyReadyPlayerIds = const {},
    this.lastVoteResult,
    this.lastEliminatedPlayerId,
    this.pendingMrWhitePlayerId,
    this.winner,
    this.phaseEndsAtEpochMs,
    this.activeWordPair,
    this.currentSpeakerId,
    this.turnEndsAtEpochMs,
    this.turnsComplete = false,
    this.turnOrder = const [],
    this.completedMatches = 0,
    this.leaderboard = const [],
  });
}

class RoleReassignmentNotice {
  final String roomCode;
  final String playerId;
  final RoleType role;
  final String? secretWord;
  final String replacedName;

  const RoleReassignmentNotice({
    required this.roomCode,
    required this.playerId,
    required this.role,
    this.secretWord,
    required this.replacedName,
  });
}

abstract class GameSessionTransport {
  Stream<RoomSnapshotDto> get snapshots;
  Stream<PrivatePlayerSecret> get privateRoles;
  Stream<ConnectionStatus> get connectionStatus;
  Stream<String> get errors;
  Stream<ChatMessage> get chatMessages;
  Stream<String> get lobbyRedirects;
  Stream<RoleReassignmentNotice> get roleReassignments;

  Future<ReconnectCredential> createRoom({
    required String playerName,
    required RoomSettingsPayload settings,
    String? avatarEmoji,
    int? avatarColorValue,
  });

  Future<ReconnectCredential> joinRoom({
    required String roomCode,
    required String playerName,
    String? avatarEmoji,
    int? avatarColorValue,
  });

  Future<void> reconnect(ReconnectCredential credential);
  Future<void> requestSync(String roomCode);
  Future<Map<String, dynamic>?> checkReconnect(ReconnectCredential credential);
  Future<void> startGame(String roomCode);
  Future<void> advanceReveal(String roomCode);
  Future<void> startVoting(String roomCode);
  Future<void> submitVote({
    required String roomCode,
    required String targetPlayerId,
  });
  Future<void> submitMrWhiteGuess({
    required String roomCode,
    required String guess,
  });
  Future<void> sendChatMessage({
    required String roomCode,
    required String text,
    String? clientMessageId,
  });
  Future<void> rematch(String roomCode);
  Future<void> returnToWaitingLobby(String roomCode);
  Future<void> leaveRoom(String roomCode);
  Future<void> dispose();
}
