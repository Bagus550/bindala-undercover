import 'dart:async';
import 'dart:convert';

import 'package:bindala_undercover/features/game/domain/entities/leaderboard_entry.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../../domain/entities/chat_message.dart';
import '../../domain/entities/player_session_models.dart';
import '../../domain/entities/role_type.dart';
import '../../domain/entities/round_phase.dart';
import '../../domain/entities/vote_result.dart';
import '../../domain/entities/word_pair.dart';
import '../../domain/repositories/game_session_repository.dart';

abstract class CredentialStore {
  Future<void> save(ReconnectCredential credential);
  Future<ReconnectCredential?> load(String roomCode);
  Future<ReconnectCredential?> loadLast();
  Future<void> clear(String roomCode);
}

class SharedPrefsCredentialStore implements CredentialStore {
  static const _prefix = 'bindala_undercover_cred_v1_';
  static const _lastRoomKey = 'bindala_undercover_last_room_v1';

  @override
  Future<void> save(ReconnectCredential credential) async {
    final prefs = await SharedPreferences.getInstance();
    final code = credential.roomCode.toUpperCase();
    await prefs.setString(
      '$_prefix$code',
      jsonEncode({
        'roomCode': code,
        'playerId': credential.playerId,
        'reconnectToken': credential.reconnectToken,
      }),
    );
    await prefs.setString(_lastRoomKey, code);
  }

  @override
  Future<ReconnectCredential?> load(String roomCode) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_prefix${roomCode.toUpperCase()}');
    if (raw == null) return null;
    final map = jsonDecode(raw) as Map<String, dynamic>;
    return ReconnectCredential(
      roomCode: map['roomCode'] as String,
      playerId: map['playerId'] as String,
      reconnectToken: map['reconnectToken'] as String,
    );
  }

  @override
  Future<ReconnectCredential?> loadLast() async {
    final prefs = await SharedPreferences.getInstance();
    final lastCode = prefs.getString(_lastRoomKey);
    if (lastCode == null || lastCode.trim().isEmpty) return null;
    return load(lastCode);
  }

  @override
  Future<void> clear(String roomCode) async {
    final prefs = await SharedPreferences.getInstance();
    final normalized = roomCode.toUpperCase();
    await prefs.remove('$_prefix$normalized');
    if (prefs.getString(_lastRoomKey) == normalized) {
      await prefs.remove(_lastRoomKey);
    }
  }
}

class OnlineGameSession implements GameSessionTransport {
  final String serverUrl;
  final CredentialStore credentialStore;

  final _snapshots = StreamController<RoomSnapshotDto>.broadcast();
  final _privateRoles = StreamController<PrivatePlayerSecret>.broadcast();
  final _connectionStatus = StreamController<ConnectionStatus>.broadcast();
  final _errors = StreamController<String>.broadcast();
  final _chatMessages = StreamController<ChatMessage>.broadcast();
  final _notices = StreamController<String>.broadcast();
  final _lobbyRedirects = StreamController<String>.broadcast();
  final _roleReassignments =
      StreamController<RoleReassignmentNotice>.broadcast();
  Stream<String> get roomNotices => _notices.stream;

  io.Socket? _socket;
  int _lastAppliedVersion = -1;
  ReconnectCredential? _activeCredential;
  bool _disposed = false;

  void _safeAdd<T>(StreamController<T> controller, T value) {
    if (_disposed || controller.isClosed) return;
    controller.add(value);
  }

  OnlineGameSession({required this.serverUrl, CredentialStore? credentialStore})
    : credentialStore = credentialStore ?? SharedPrefsCredentialStore();

  @override
  Stream<RoomSnapshotDto> get snapshots => _snapshots.stream;

  @override
  Stream<PrivatePlayerSecret> get privateRoles => _privateRoles.stream;

  @override
  Stream<ConnectionStatus> get connectionStatus => _connectionStatus.stream;

  @override
  Stream<String> get errors => _errors.stream;

  @override
  Stream<ChatMessage> get chatMessages => _chatMessages.stream;

  @override
  Stream<String> get lobbyRedirects => _lobbyRedirects.stream;

  @override
  Stream<RoleReassignmentNotice> get roleReassignments =>
      _roleReassignments.stream;

  Future<io.Socket> _ensureSocket() async {
    if (_socket != null) {
      if (!_socket!.connected) {
        _safeAdd(_connectionStatus, ConnectionStatus.reconnecting);
        _socket!.connect();
      }
      return _socket!;
    }

    _safeAdd(_connectionStatus, ConnectionStatus.connecting);
    final socket = io.io(
      serverUrl,
      io.OptionBuilder()
          .setTransports(['websocket', 'polling'])
          .disableAutoConnect()
          .enableReconnection()
          .setReconnectionAttempts(10)
          .setReconnectionDelay(1000)
          .build(),
    );

    socket.on('room_notice', (data) {
      if (_disposed || data is! Map) return;
      final msg = data['message']?.toString().trim();
      if (msg != null && msg.isNotEmpty) {
        _safeAdd(_notices, msg);
      }
    });

    socket.onConnect((_) async {
      if (_disposed) return;
      _safeAdd(_connectionStatus, ConnectionStatus.connected);
      final cred = _activeCredential;
      if (cred != null) {
        _lastAppliedVersion = -1;
        socket.emit('reconnect_room', {
          'roomCode': cred.roomCode,
          'playerId': cred.playerId,
          'reconnectToken': cred.reconnectToken,
        });
      }
    });

    socket.onReconnectAttempt((_) {
      _safeAdd(_connectionStatus, ConnectionStatus.reconnecting);
    });

    socket.onDisconnect((_) {
      _safeAdd(_connectionStatus, ConnectionStatus.disconnected);
    });

    socket.on('room_snapshot', (data) {
      if (_disposed || data is! Map) return;
      final dto = _parseSnapshot(Map<String, dynamic>.from(data));
      if (dto.roomCode != _activeCredential?.roomCode) {
        _lastAppliedVersion = -1;
      }
      if (dto.version <= _lastAppliedVersion) return;
      _lastAppliedVersion = dto.version;
      _safeAdd(_snapshots, dto);
    });

    socket.on('private_role', (data) {
      if (_disposed || data is! Map) return;
      final map = Map<String, dynamic>.from(data);
      _safeAdd(
        _privateRoles,
        PrivatePlayerSecret(
          roomCode: (map['roomCode'] as String).toUpperCase(),
          playerId: map['playerId'] as String,
          role: _parseRole(map['role'] as String?),
          secretWord: map['secretWord'] as String?,
        ),
      );
    });

    socket.on('room_error', (data) {
      if (_disposed) return;
      if (data is Map && data['message'] != null) {
        _safeAdd(_errors, data['message'].toString());
      }
    });

    socket.on('returned_to_lobby', (data) {
      if (_disposed) return;
      if (data is Map && data['reason'] != null) {
        _safeAdd(_lobbyRedirects, data['reason'].toString());
      }
    });

    socket.on('role_reassigned', (data) {
      if (_disposed || data is! Map) return;
      final map = Map<String, dynamic>.from(data);
      final parsedRole = _parseRole(map['role'] as String?);
      if (parsedRole == null) return;
      _safeAdd(
        _roleReassignments,
        RoleReassignmentNotice(
          roomCode: (map['roomCode'] ?? '').toString().toUpperCase(),
          playerId: (map['playerId'] ?? '').toString(),
          role: parsedRole,
          secretWord: map['secretWord'] as String?,
          replacedName: (map['replacedName'] ?? 'Pemain').toString(),
        ),
      );
    });

    socket.on('chat_message', (data) {
      if (_disposed || data is! Map) return;
      final map = Map<String, dynamic>.from(data);
      final text = map['text']?.toString().trim() ?? '';
      if (text.isEmpty) return;
      final rawTs = map['timestamp'];
      final timestamp = switch (rawTs) {
        int ms => DateTime.fromMillisecondsSinceEpoch(ms),
        num n => DateTime.fromMillisecondsSinceEpoch(n.toInt()),
        String s => DateTime.tryParse(s) ?? DateTime.now(),
        _ => DateTime.now(),
      };
      _safeAdd(
        _chatMessages,
        ChatMessage(
          id:
              (map['id'] ??
                      map['clientMessageId'] ??
                      '${timestamp.microsecondsSinceEpoch}')
                  .toString(),
          senderId: (map['senderId'] ?? '').toString(),
          senderName: (map['senderName'] ?? 'Pemain').toString(),
          text: text,
          timestamp: timestamp,
          senderAvatarEmoji: map['avatarEmoji'] as String?,
          senderAvatarColorValue: (map['avatarColorValue'] as num?)?.toInt(),
        ),
      );
    });

    _socket = socket;
    socket.connect();

    final completer = Completer<void>();
    socket.once('connect', (_) {
      if (!completer.isCompleted) {
        completer.complete();
      }
    });
    socket.once('connect_error', (err) {
      if (!completer.isCompleted) {
        completer.completeError(StateError('Gagal terhubung ke server: $err'));
      }
    });
    await completer.future.timeout(const Duration(seconds: 10));
    return socket;
  }

  Future<ReconnectCredential> _authAck(
    String event,
    Map<String, dynamic> payload,
  ) async {
    final socket = await _ensureSocket();
    final completer = Completer<ReconnectCredential>();

    socket.emitWithAck(
      event,
      payload,
      ack: (res) {
        if (res is Map && res['ok'] == true) {
          final cred = ReconnectCredential(
            roomCode: (res['roomCode'] as String).toUpperCase(),
            playerId: res['playerId'] as String,
            reconnectToken: res['reconnectToken'] as String,
          );
          _activeCredential = cred;
          _lastAppliedVersion = -1;
          credentialStore.save(cred).then((_) {
            if (!completer.isCompleted) completer.complete(cred);
          });
        } else {
          final msg =
              (res is Map ? res['message'] : null) ?? 'Autentikasi room gagal.';
          if (!completer.isCompleted) {
            completer.completeError(StateError(msg.toString()));
          }
        }
      },
    );

    return completer.future.timeout(const Duration(seconds: 10));
  }

  @override
  Future<ReconnectCredential> createRoom({
    required String playerName,
    required RoomSettingsPayload settings,
    String? avatarEmoji,
    int? avatarColorValue,
  }) {
    return _authAck('create_room', {
      'name': playerName,
      'avatarEmoji': avatarEmoji,
      'avatarColorValue': avatarColorValue,
      'settings': settings.toJson(),
    });
  }

  @override
  Future<ReconnectCredential> joinRoom({
    required String roomCode,
    required String playerName,
    String? avatarEmoji,
    int? avatarColorValue,
  }) {
    return _authAck('join_room', {
      'roomCode': roomCode.trim().toUpperCase(),
      'name': playerName,
      'avatarEmoji': avatarEmoji,
      'avatarColorValue': avatarColorValue,
    });
  }

  @override
  Future<void> reconnect(ReconnectCredential credential) async {
    _activeCredential = credential;
    _lastAppliedVersion = -1;
    final socket = await _ensureSocket();
    final completer = Completer<void>();
    socket.emitWithAck(
      'reconnect_room',
      {
        'roomCode': credential.roomCode.toUpperCase(),
        'playerId': credential.playerId,
        'reconnectToken': credential.reconnectToken,
      },
      ack: (res) {
        if (res is Map && res['ok'] == true) {
          credentialStore.save(credential).then((_) {
            if (!completer.isCompleted) completer.complete();
          });
        } else {
          final msg =
              (res is Map ? res['message'] : null) ??
              'Gagal bergabung kembali ke room.';
          if (!completer.isCompleted) {
            completer.completeError(StateError(msg.toString()));
          }
        }
      },
    );
    await completer.future.timeout(const Duration(seconds: 10));
  }

  @override
  Future<void> requestSync(String roomCode) async {
    final socket = await _ensureSocket();
    _lastAppliedVersion = -1;
    socket.emit('request_room_sync', {'roomCode': roomCode.toUpperCase()});
  }

  @override
  Future<Map<String, dynamic>?> checkReconnect(
    ReconnectCredential credential,
  ) async {
    final socket = await _ensureSocket();
    final completer = Completer<Map<String, dynamic>?>();
    socket.emitWithAck(
      'check_reconnect',
      {
        'roomCode': credential.roomCode.toUpperCase(),
        'playerId': credential.playerId,
        'reconnectToken': credential.reconnectToken,
      },
      ack: (res) {
        if (!completer.isCompleted) {
          if (res is Map) {
            completer.complete(Map<String, dynamic>.from(res));
          } else {
            completer.complete(null);
          }
        }
      },
    );
    return completer.future.timeout(const Duration(seconds: 8));
  }

  @override
  Future<void> startGame(String roomCode) async {
    final socket = await _ensureSocket();
    socket.emit('start_game', {'roomCode': roomCode.toUpperCase()});
  }

  @override
  Future<void> advanceReveal(String roomCode) async {
    final socket = await _ensureSocket();
    socket.emit('advance_reveal', {'roomCode': roomCode.toUpperCase()});
  }

  @override
  Future<void> startVoting(String roomCode) async {
    final socket = await _ensureSocket();
    socket.emit('start_voting', {'roomCode': roomCode.toUpperCase()});
  }

  @override
  Future<void> submitVote({
    required String roomCode,
    required String targetPlayerId,
  }) async {
    final socket = await _ensureSocket();
    socket.emit('submit_vote', {
      'roomCode': roomCode.toUpperCase(),
      'targetPlayerId': targetPlayerId,
    });
  }

  @override
  Future<void> submitMrWhiteGuess({
    required String roomCode,
    required String guess,
  }) async {
    final socket = await _ensureSocket();
    socket.emit('submit_mr_white_guess', {
      'roomCode': roomCode.toUpperCase(),
      'guess': guess,
    });
  }

  @override
  Future<void> sendChatMessage({
    required String roomCode,
    required String text,
    String? clientMessageId,
  }) async {
    final socket = await _ensureSocket();
    socket.emit('send_chat_message', {
      'roomCode': roomCode.toUpperCase(),
      'text': text,
      'clientMessageId': ?clientMessageId,
    });
  }

  @override
  Future<void> rematch(String roomCode) async {
    final socket = await _ensureSocket();
    socket.emit('rematch', {'roomCode': roomCode.toUpperCase()});
  }

  @override
  Future<void> returnToWaitingLobby(String roomCode) async {
    final socket = await _ensureSocket();
    socket.emit('return_to_lobby', {'roomCode': roomCode.toUpperCase()});
  }

  @override
  Future<void> leaveRoom(String roomCode) async {
    final normalized = roomCode.toUpperCase();
    // Clear active credential immediately so onConnect won't auto-rejoin.
    if (_activeCredential?.roomCode == normalized) {
      _activeCredential = null;
    }

    final socket = _socket;
    if (socket != null && socket.connected) {
      final completer = Completer<void>();
      socket.emitWithAck(
        'leave_room',
        {'roomCode': normalized},
        ack: (_) {
          if (!completer.isCompleted) completer.complete();
        },
      );
      try {
        await completer.future.timeout(const Duration(seconds: 3));
      } catch (_) {
        // Proceed with cleanup even if server ack times out.
      }
    } else if (socket != null) {
      socket.emit('leave_room', {'roomCode': normalized});
    }

    await credentialStore.clear(normalized);
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    final socket = _socket;
    _socket = null;
    socket?.clearListeners();
    socket?.disconnect();
    socket?.dispose();
    if (!_snapshots.isClosed) await _snapshots.close();
    if (!_privateRoles.isClosed) await _privateRoles.close();
    if (!_connectionStatus.isClosed) await _connectionStatus.close();
    if (!_errors.isClosed) await _errors.close();
    if (!_chatMessages.isClosed) await _chatMessages.close();
    if (!_notices.isClosed) await _notices.close();
    if (!_lobbyRedirects.isClosed) await _lobbyRedirects.close();
    if (!_roleReassignments.isClosed) await _roleReassignments.close();
    if (!_notices.isClosed) await _notices.close();
  }

  RoomSnapshotDto _parseSnapshot(Map<String, dynamic> json) {
    final rawPlayers = (json['players'] as List? ?? const []);
    final players = rawPlayers.map((item) {
      final m = Map<String, dynamic>.from(item as Map);
      return PlayerIdentity(
        id: m['id'] as String,
        name: m['name'] as String,
        isAlive: m['isAlive'] as bool? ?? true,
        isHost: m['isHost'] as bool? ?? false,
        isConnected: m['isConnected'] as bool? ?? true,
        avatarEmoji: m['avatarEmoji'] as String?,
        avatarColorValue: (m['avatarColorValue'] as num?)?.toInt(),
        role: _parseRole(m['role'] as String?),
      );
    }).toList();

    final rawSettings = Map<String, dynamic>.from(
      json['settings'] as Map? ?? const {},
    );
    final rawVotes = Map<String, dynamic>.from(
      json['votes'] as Map? ?? const {},
    );
    final rawSubmitted = (json['submittedVoterIds'] as List? ?? const [])
        .map((e) => e.toString())
        .toSet();
    final rawVotingReady = (json['votingReadyPlayerIds'] as List? ?? const [])
        .map((e) => e.toString())
        .toSet();
    final rawLobbyReady = (json['lobbyReadyPlayerIds'] as List? ?? const [])
        .map((e) => e.toString())
        .toSet();

    VoteResult? voteResult;
    if (json['lastVoteResult'] is Map) {
      final vr = Map<String, dynamic>.from(json['lastVoteResult'] as Map);
      final outcomeStr = vr['outcome'] as String?;
      final outcome = outcomeStr == 'tieSkip'
          ? VoteOutcomeType.tieSkip
          : VoteOutcomeType.eliminated;
      final tiedIds = (vr['tiedPlayerIds'] as List? ?? const [])
          .map((e) => e.toString())
          .toList();
      final rawTally = vr['tally'] is Map
          ? Map<String, dynamic>.from(vr['tally'] as Map)
          : const <String, dynamic>{};
      voteResult = VoteResult(
        outcome: outcome,
        targetPlayerId: vr['targetPlayerId'] as String?,
        tiedPlayerIds: tiedIds,
        tally: rawTally.map(
          (k, v) => MapEntry(k.toString(), (v as num?)?.toInt() ?? 0),
        ),
      );
    }

    final category = rawSettings['category'] as String? ?? 'Makanan & Minuman';
    WordPair? activeWordPair;
    if (json['activeWordPair'] is Map) {
      final wp = Map<String, dynamic>.from(json['activeWordPair'] as Map);
      activeWordPair = WordPair(
        id: (wp['id'] ?? '').toString(),
        category: category,
        civilian: (wp['civilian'] ?? '').toString(),
        undercover: (wp['undercover'] ?? '').toString(),
      );
    }

    final turnOrder = (json['turnOrder'] as List? ?? const [])
        .map((e) => e.toString())
        .toList();

    return RoomSnapshotDto(
      roomCode: (json['roomCode'] as String).toUpperCase(),
      version: (json['version'] as num?)?.toInt() ?? 0,
      phase: RoundPhase.values.byName(json['phase'] as String? ?? 'lobby'),
      roundNumber: (json['roundNumber'] as num?)?.toInt() ?? 1,
      hostId: json['hostId'] as String? ?? '',
      settings: RoomSettingsPayload(
        playerCount:
            (rawSettings['playerCount'] as num?)?.toInt() ??
            players.length.clamp(3, 12),
        undercoverCount: (rawSettings['undercoverCount'] as num?)?.toInt() ?? 1,
        mrWhiteCount: (rawSettings['mrWhiteCount'] as num?)?.toInt() ?? 1,
        category: category,
        useTimer: rawSettings['useTimer'] as bool? ?? true,
        totalRounds: ((rawSettings['totalRounds'] as num?)?.toInt() ?? 3).clamp(
          1,
          10,
        ),
      ),
      players: players,
      votes: rawVotes.map((k, v) => MapEntry(k.toString(), v.toString())),
      submittedVoterIds: rawSubmitted,
      votingReadyPlayerIds: rawVotingReady,
      lobbyReadyPlayerIds: rawLobbyReady,
      lastVoteResult: voteResult,
      lastEliminatedPlayerId: json['lastEliminatedPlayerId'] as String?,
      pendingMrWhitePlayerId: json['pendingMrWhitePlayerId'] as String?,
      winner: _parseRole(json['winner'] as String?),
      phaseEndsAtEpochMs: (json['phaseEndsAtEpochMs'] as num?)?.toInt(),
      activeWordPair: activeWordPair,
      currentSpeakerId: json['currentSpeakerId'] as String?,
      turnEndsAtEpochMs: (json['turnEndsAtEpochMs'] as num?)?.toInt(),
      turnsComplete: json['turnsComplete'] as bool? ?? false,
      turnOrder: turnOrder,
      completedMatches: (json['completedMatches'] as num?)?.toInt() ?? 0,
      leaderboard: _parseLeaderboard(json['leaderboard']),
    );
  }

  List<LeaderboardEntry> _parseLeaderboard(Object? raw) {
    if (raw is! List) return const [];
    return raw.whereType().map((item) {
      final m = Map<String, dynamic>.from(item);
      return LeaderboardEntry(
        playerKey: (m['playerKey'] ?? m['playerId'] ?? '').toString(),
        playerName: (m['playerName'] ?? m['name'] ?? 'Pemain').toString(),
        avatarEmoji: m['avatarEmoji'] as String?,
        avatarColorValue: (m['avatarColorValue'] as num?)?.toInt(),
        totalScore: (m['totalScore'] as num?)?.toInt() ?? 0,
        wins: (m['wins'] as num?)?.toInt() ?? 0,
        roundsPlayed: (m['roundsPlayed'] as num?)?.toInt() ?? 0,
        lastRoundDelta: (m['lastRoundDelta'] as num?)?.toInt() ?? 0,
      );
    }).toList();
  }

  RoleType? _parseRole(String? value) {
    if (value == null) return null;
    return switch (value) {
      'civilian' => RoleType.civilian,
      'undercover' => RoleType.undercover,
      'mrWhite' || 'mr_white' => RoleType.mrWhite,
      _ => null,
    };
  }
}
