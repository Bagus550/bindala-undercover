import 'role_type.dart';

enum GameSessionMode { offlinePassAndPlay, onlineRoom }

enum ConnectionStatus { disconnected, connecting, connected, reconnecting }

class PlayerIdentity {
  final String id;
  final String name;
  final bool isAlive;
  final bool isHost;
  final bool isConnected;
  final String? avatarEmoji;
  final int? avatarColorValue;
  final RoleType? role;

  const PlayerIdentity({
    required this.id,
    required this.name,
    this.isAlive = true,
    this.isHost = false,
    this.isConnected = true,
    this.avatarEmoji,
    this.avatarColorValue,
    this.role,
  });
}

class PrivatePlayerSecret {
  final String roomCode;
  final String playerId;
  final RoleType? role;
  final String? secretWord;

  const PrivatePlayerSecret({
    required this.roomCode,
    required this.playerId,
    this.role,
    this.secretWord,
  });
}

class ReconnectCredential {
  final String roomCode;
  final String playerId;
  final String reconnectToken;

  const ReconnectCredential({
    required this.roomCode,
    required this.playerId,
    required this.reconnectToken,
  });
}
