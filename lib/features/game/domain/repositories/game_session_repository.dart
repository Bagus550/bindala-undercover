import 'dart:async';

import '../../domain/entities/chat_message.dart';
import '../../domain/entities/player_session_models.dart';
import '../../domain/entities/role_type.dart';
import '../../domain/entities/round_phase.dart';
import '../../domain/entities/vote_result.dart';

class RoomSettingsPayload {
  final int playerCount;
  final int undercoverCount;
  final int mrWhiteCount;
  final String category;
  final bool useTimer;

  const RoomSettingsPayload({
    required this.playerCount,
    required this.undercoverCount,
    required this.mrWhiteCount,
    required this.category,
    required this.useTimer,
  });

  Map<String, dynamic> toJson() => {
    'playerCount': playerCount,
    'undercoverCount': undercoverCount,
    'mrWhiteCount': mrWhiteCount,
    'category': category,
    'useTimer': useTimer,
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
  final VoteResult? lastVoteResult;
  final String? lastEliminatedPlayerId;
  final String? pendingMrWhitePlayerId;
  final RoleType? winner;
  final int? phaseEndsAtEpochMs;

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
    this.lastVoteResult,
    this.lastEliminatedPlayerId,
    this.pendingMrWhitePlayerId,
    this.winner,
    this.phaseEndsAtEpochMs,
  });
}

abstract class GameSessionTransport {
  Stream<RoomSnapshotDto> get snapshots;
  Stream<PrivatePlayerSecret> get privateRoles;
  Stream<ConnectionStatus> get connectionStatus;
  Stream<String> get errors;
  Stream<ChatMessage> get chatMessages;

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
  Future<void> leaveRoom(String roomCode);
  Future<void> dispose();
}
