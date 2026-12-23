import 'dart:async';

import 'package:bindala_undercover/core/services/sfx_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/chat_message.dart';
import '../../domain/entities/player.dart';
import '../../domain/entities/player_session_models.dart';
import '../../domain/entities/round_phase.dart';
import '../../domain/entities/vote_result.dart';
import '../bloc/game_cubit.dart';
import '../bloc/game_state.dart';
import '../widgets/player_avatar.dart';
import '../widgets/sticky_action_bar.dart';

class DiscussionPage extends StatefulWidget {
  const DiscussionPage({super.key});

  @override
  State<DiscussionPage> createState() => _DiscussionPageState();
}

class _DiscussionPageState extends State<DiscussionPage>
    with WidgetsBindingObserver {
  static const int _defaultSeconds = 120;
  static const int _minDiscussionSeconds = 30;
  static const Duration _tipInterval = Duration(seconds: 10);

  static const List<String> _discussionTips = [
    'Jangan sebut kata rahasiamu terlalu gamblang — Mr. White bisa langsung menebaknya!',
    'Perhatikan pemain yang jawabannya terlalu umum atau sekadar ikut-ikutan.',
    'Undercover punya kata yang mirip. Cari petunjuk yang terasa sedikit janggal.',
    'Civilian boleh memberi petunjuk agak spesifik supaya penyusup kebingungan.',
    'Boleh menuduh dan berargumen, tapi jangan sampai salah membuang sesama Civilian!',
    'Pemain yang terlalu cepat menyalahkan orang lain patut ikut dicurigai.',
    'Jika kamu Mr. White, tetap tenang dan ikuti konteks jawaban pemain lain.',
    'Amati ekspresi, nada suara, dan jeda berpikir saat seseorang bicara.',
    'Jika ragu, bandingkan kemiripan dua jawaban yang paling bertolak belakang.',
    'Dengarkan baik-baik siapa yang mengubah arah pembicaraan saat terdesak.',
  ];

  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  Timer? _clockTimer;
  Timer? _tipTimer;

  DateTime? _segmentStartedAt;
  int _elapsedBeforeSegmentMs = 0;
  int _elapsedSeconds = 0;
  int _remainingSeconds = _defaultSeconds;
  int _turnRemainingSeconds = 0;
  bool _isRunning = false;
  bool _countdownPlayed = false;
  bool _pendingAutoVoting = false;

  late int _trackedRound;
  int _tipIndex = 0;
  int _lastMessageCount = 0;
  String? _mentionQuery;
  int _mentionStartIndex = -1;
  String? _lastTurnSpeakerId;
  int? _lastTurnEndsAtEpochMs;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final state = context.read<GameCubit>().state;
    _trackedRound = state.roundNumber;
    _lastMessageCount = state.chatMessages.length;
    _turnRemainingSeconds = _computeTurnRemaining(state);
    _lastTurnSpeakerId = state.currentSpeakerId;
    _lastTurnEndsAtEpochMs = state.turnEndsAtEpochMs;
    if (state.phase == RoundPhase.discussion) {
      _startClock(reset: true, notify: false);
      _startTipTimer();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _notifyIfMyTurn(context.read<GameCubit>().state, forceCheck: true);
      });
    }
    _messageController.addListener(_updateMentionState);
  }

  void _notifyIfMyTurn(GameState state, {bool forceCheck = false}) {
    if (!state.isOnline ||
        state.phase != RoundPhase.discussion ||
        state.turnsComplete) {
      _lastTurnSpeakerId = state.currentSpeakerId;
      _lastTurnEndsAtEpochMs = state.turnEndsAtEpochMs;
      return;
    }

    final isMyTurn =
        (state.localPlayer?.isAlive ?? false) &&
        state.currentSpeakerId != null &&
        state.currentSpeakerId == state.localPlayerId;
    final turnChanged =
        state.currentSpeakerId != _lastTurnSpeakerId ||
        state.turnEndsAtEpochMs != _lastTurnEndsAtEpochMs;

    _lastTurnSpeakerId = state.currentSpeakerId;
    _lastTurnEndsAtEpochMs = state.turnEndsAtEpochMs;

    if (isMyTurn && (forceCheck || turnChanged)) {
      HapticFeedback.heavyImpact();
      HapticFeedback.vibrate();
      SfxService.instance.play(SfxCue.subtleTick);
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              duration: Duration(seconds: 3),
              content: Text('Giliranmu! Segera berikan 1 petunjuk.'),
            ),
          );
      }
    }
  }

  @override
  void dispose() {
    _messageController.removeListener(_updateMentionState);
    WidgetsBinding.instance.removeObserver(this);
    _stopClock(notify: false);
    _tipTimer?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycleState) {
    if (lifecycleState != AppLifecycleState.resumed || !mounted) return;
    final gameState = context.read<GameCubit>().state;
    if (gameState.phase != RoundPhase.discussion) return;

    if (_isRunning) {
      _syncClock();
      return;
    }

    if (gameState.isOnline &&
        gameState.isHost &&
        gameState.useTimer &&
        _remainingSeconds <= 0) {
      _pendingAutoVoting = true;
      _retryOnlineStartVotingIfConnected(gameState);
    }
  }

  int _computeTurnRemaining(GameState state) {
    if (!state.isOnline || state.turnsComplete || state.turnEndsAtEpochMs == null) {
      return 0;
    }
    final remainingMs =
        state.turnEndsAtEpochMs! - DateTime.now().millisecondsSinceEpoch;
    if (remainingMs <= 0) return 0;
    return (remainingMs / 1000).ceil();
  }

  int _currentElapsedMs() {
    if (!_isRunning || _segmentStartedAt == null) {
      return _elapsedBeforeSegmentMs;
    }
    return _elapsedBeforeSegmentMs +
        DateTime.now().difference(_segmentStartedAt!).inMilliseconds;
  }

  void _startClock({bool reset = false, bool notify = true}) {
    _clockTimer?.cancel();
    if (reset) {
      _elapsedBeforeSegmentMs = 0;
      _elapsedSeconds = 0;
      _remainingSeconds = _defaultSeconds;
      _countdownPlayed = false;
      _pendingAutoVoting = false;
    }

    _isRunning = true;
    _segmentStartedAt = DateTime.now();
    if (notify && mounted) {
      setState(() {});
    }

    _clockTimer = Timer.periodic(
      const Duration(milliseconds: 250),
      (_) => _syncClock(),
    );
  }

  void _stopClock({bool notify = true}) {
    if (_isRunning && _segmentStartedAt != null) {
      _elapsedBeforeSegmentMs +=
          DateTime.now().difference(_segmentStartedAt!).inMilliseconds;
    }
    _clockTimer?.cancel();
    _clockTimer = null;
    _segmentStartedAt = null;
    _isRunning = false;
    if (notify && mounted) {
      setState(() {});
    }
  }

  void _syncClock() {
    if (!mounted || !_isRunning || _segmentStartedAt == null) return;

    final state = context.read<GameCubit>().state;
    if (state.phase != RoundPhase.discussion) {
      _stopClock(notify: false);
      return;
    }

    final elapsedMs = _currentElapsedMs();
    final nextElapsed = (elapsedMs ~/ 1000).clamp(0, 86400);
    final nextTurnRemaining = _computeTurnRemaining(state);
    final int remainingMs;
    if (state.isOnline && state.phaseEndsAtEpochMs != null) {
      remainingMs =
          state.phaseEndsAtEpochMs! - DateTime.now().millisecondsSinceEpoch;
    } else {
      remainingMs = (_defaultSeconds * 1000) - elapsedMs;
    }
    final nextRemaining = remainingMs <= 0
        ? 0
        : (remainingMs / 1000).ceil().clamp(0, _defaultSeconds);

    if (state.useTimer && nextRemaining <= 0) {
      _clockTimer?.cancel();
      _clockTimer = null;
      _segmentStartedAt = null;
      _elapsedBeforeSegmentMs = _defaultSeconds * 1000;
      setState(() {
        _elapsedSeconds = nextElapsed < _defaultSeconds
            ? _defaultSeconds
            : nextElapsed;
        _remainingSeconds = 0;
        _turnRemainingSeconds = nextTurnRemaining;
        _isRunning = false;
      });
      if (!state.isOnline) {
        _forceEnterVoting();
      } else if (state.isHost) {
        _pendingAutoVoting = true;
        _retryOnlineStartVotingIfConnected(state);
      }
      return;
    }

    if (state.useTimer &&
        !_countdownPlayed &&
        nextRemaining > 0 &&
        nextRemaining <= 10) {
      _countdownPlayed = true;
      SfxService.instance.play(SfxCue.countdown);
    }

    if (nextElapsed != _elapsedSeconds ||
        nextRemaining != _remainingSeconds ||
        nextTurnRemaining != _turnRemainingSeconds) {
      setState(() {
        _elapsedSeconds = nextElapsed;
        _remainingSeconds = nextRemaining;
        _turnRemainingSeconds = nextTurnRemaining;
      });
    }
  }

  void _retryOnlineStartVotingIfConnected(GameState state) {
    if (!_pendingAutoVoting || !state.isOnline || !state.isHost) return;
    if (state.connectionStatus != ConnectionStatus.connected) return;
    _pendingAutoVoting = false;
    _forceEnterVoting();
  }

  void _forceEnterVoting() {
    SfxService.instance.stop();
    if (!mounted) return;
    context.read<GameCubit>().startVoting();
  }

  void _startTipTimer() {
    _tipTimer?.cancel();
    _tipTimer = Timer.periodic(_tipInterval, (_) {
      if (!mounted) return;
      _advanceTip(manual: false);
    });
  }

  void _advanceTip({required bool manual}) {
    if (manual) {
      SfxService.instance.play(SfxCue.subtleTick);
      _startTipTimer();
    }
    setState(() {
      _tipIndex = (_tipIndex + 1) % _discussionTips.length;
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _updateMentionState() {
    final text = _messageController.text;
    final selection = _messageController.selection;
    final cursor = selection.isValid ? selection.baseOffset : text.length;
    if (cursor <= 0 || cursor > text.length) {
      if (_mentionQuery != null) {
        setState(() {
          _mentionQuery = null;
          _mentionStartIndex = -1;
        });
      }
      return;
    }

    final beforeCursor = text.substring(0, cursor);
    final atIndex = beforeCursor.lastIndexOf('@');
    if (atIndex < 0) {
      if (_mentionQuery != null) {
        setState(() {
          _mentionQuery = null;
          _mentionStartIndex = -1;
        });
      }
      return;
    }

    if (atIndex > 0 && !RegExp(r'\s').hasMatch(beforeCursor[atIndex - 1])) {
      if (_mentionQuery != null) {
        setState(() {
          _mentionQuery = null;
          _mentionStartIndex = -1;
        });
      }
      return;
    }

    final query = beforeCursor.substring(atIndex + 1);
    if (query.contains('\n') || query.length > 24) {
      if (_mentionQuery != null) {
        setState(() {
          _mentionQuery = null;
          _mentionStartIndex = -1;
        });
      }
      return;
    }

    if (_mentionQuery != query || _mentionStartIndex != atIndex) {
      setState(() {
        _mentionQuery = query;
        _mentionStartIndex = atIndex;
      });
    }
  }

  void _insertMention(Player player) {
    final text = _messageController.text;
    final selection = _messageController.selection;
    final cursor = selection.isValid ? selection.baseOffset : text.length;
    if (_mentionStartIndex < 0 || _mentionStartIndex > cursor) return;

    final insertion = '@${player.name} ';
    final updated =
        text.substring(0, _mentionStartIndex) +
        insertion +
        text.substring(cursor);
    final nextCursor = _mentionStartIndex + insertion.length;

    SfxService.instance.play(SfxCue.subtleTick);
    _messageController.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: nextCursor),
    );
    setState(() {
      _mentionQuery = null;
      _mentionStartIndex = -1;
    });
  }

  void _handleSend(GameState state) {
    if (!state.isOnline) return;
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    context.read<GameCubit>().sendChatMessage(text);
    _messageController.clear();
    if (_mentionQuery != null) {
      setState(() {
        _mentionQuery = null;
        _mentionStartIndex = -1;
      });
    }
    SfxService.instance.play(SfxCue.subtleTick);
    _scrollToBottom();
  }

  void _handleStateSync(GameState state) {
    if (state.chatMessages.length != _lastMessageCount) {
      _lastMessageCount = state.chatMessages.length;
      _scrollToBottom();
    }

    final nextTurnRemaining = _computeTurnRemaining(state);
    if (nextTurnRemaining != _turnRemainingSeconds && mounted) {
      setState(() {
        _turnRemainingSeconds = nextTurnRemaining;
      });
    }

    _notifyIfMyTurn(state);

    if (state.phase != RoundPhase.discussion) {
      _pendingAutoVoting = false;
      _stopClock(notify: false);
      _tipTimer?.cancel();
      return;
    }

    final roundChanged = _trackedRound != state.roundNumber;
    if (roundChanged) {
      _trackedRound = state.roundNumber;
      _tipIndex = (_tipIndex + 1) % _discussionTips.length;
      _startClock(reset: true);
      _startTipTimer();
      return;
    }

    if (!state.useTimer && !_isRunning) {
      _pendingAutoVoting = false;
      _startClock(reset: false);
      return;
    }

    if (state.isOnline &&
        state.useTimer &&
        state.phaseEndsAtEpochMs != null) {
      final remainingMs =
          state.phaseEndsAtEpochMs! - DateTime.now().millisecondsSinceEpoch;
      if (!_isRunning && remainingMs > 0) {
        _pendingAutoVoting = false;
        _startClock(reset: false);
        return;
      }
      if (_isRunning) {
        _syncClock();
        return;
      }
    }

    if (state.isOnline &&
        state.isHost &&
        state.useTimer &&
        _remainingSeconds <= 0 &&
        state.connectionStatus == ConnectionStatus.connected) {
      _retryOnlineStartVotingIfConnected(state);
    }
  }

  void _toggleTimer() {
    final state = context.read<GameCubit>().state;
    SfxService.instance.play(SfxCue.subtleTick);
    if (state.isOnline) {
      if (!state.isHost) return;
      if (_remainingSeconds <= 0) {
        _pendingAutoVoting = false;
        _forceEnterVoting();
        return;
      }
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Timer mode online disinkronkan oleh server dan belum bisa dijeda.',
            ),
          ),
        );
      return;
    }
    if (_isRunning) {
      _stopClock();
      return;
    }

    _startClock(reset: _remainingSeconds <= 0);
  }

  String _formatTimer(int seconds) {
    final mins = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  String _formatClockTime(DateTime timestamp) {
    final hh = timestamp.hour.toString().padLeft(2, '0');
    final mm = timestamp.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  Widget? _buildTieBanner(GameState state, ThemeData theme) {
    final result = state.lastVoteResult;
    if (result == null || result.outcome != VoteOutcomeType.tieSkip) {
      return null;
    }
    final tiedNames = result.tiedPlayerIds
        .map(
          (id) => state.players
              .where((p) => p.id == id)
              .map((p) => p.name)
              .firstOrNull,
        )
        .whereType<String>()
        .toList();
    final description = tiedNames.isNotEmpty
        ? 'Voting sebelumnya seri antara ${tiedNames.join(" & ")}. Tidak ada yang tereliminasi.'
        : 'Voting sebelumnya seri. Tidak ada pemain yang tereliminasi.';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.gutterLg,
        vertical: AppSpacing.gutterSm,
      ),
      decoration: BoxDecoration(
        color: AppColors.tertiary.withValues(alpha: 0.1),
        border: Border(
          bottom: BorderSide(
            color: AppColors.tertiary.withValues(alpha: 0.28),
          ),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.balance_rounded,
            size: 18,
            color: AppColors.tertiary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              description,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.tertiary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocConsumer<GameCubit, GameState>(
      listenWhen: (prev, curr) =>
          prev.roundNumber != curr.roundNumber ||
          prev.useTimer != curr.useTimer ||
          prev.phase != curr.phase ||
          prev.connectionStatus != curr.connectionStatus ||
          prev.phaseEndsAtEpochMs != curr.phaseEndsAtEpochMs ||
          prev.currentSpeakerId != curr.currentSpeakerId ||
          prev.turnEndsAtEpochMs != curr.turnEndsAtEpochMs ||
          prev.turnsComplete != curr.turnsComplete ||
          prev.chatMessages.length != curr.chatMessages.length,
      listener: (context, state) => _handleStateSync(state),
      builder: (context, state) {
        final cubit = context.read<GameCubit>();
        final alivePlayers = state.alivePlayers;

        if (alivePlayers.isEmpty) {
          return const Scaffold(
            body: Center(child: Text('Tidak ada pemain aktif.')),
          );
        }

        final isTimerExpired = state.useTimer && _remainingSeconds <= 0;
        final secondsUntilVote = isTimerExpired
            ? 0
            : (_minDiscussionSeconds - _elapsedSeconds).clamp(
                0,
                _minDiscussionSeconds,
              );
        final canVote = secondsUntilVote == 0;
        final isWarning = state.useTimer && _remainingSeconds <= 10;
        final timerColor = isWarning ? AppColors.error : AppColors.primary;
        final canTapTimer = !state.isOnline || state.isHost;
        final isOfflinePaused =
            !state.isOnline && state.useTimer && !_isRunning && !isTimerExpired;
        final IconData? statusIcon = state.isOnline
            ? (state.isHost && isTimerExpired
                  ? Icons.arrow_forward_rounded
                  : null)
            : (isTimerExpired
                  ? Icons.arrow_forward_rounded
                  : (_isRunning ? Icons.pause : Icons.play_arrow));
        final statusMessage = isTimerExpired
            ? (state.isOnline && !state.isHost
                  ? 'Waktu habis · Menunggu host mulai voting'
                  : 'Waktu habis! Lanjut ke voting.')
            : isOfflinePaused
            ? 'Diskusi dijeda · Ketuk timer untuk lanjut'
            : canVote
            ? 'Voting sudah terbuka'
            : 'Voting terbuka dalam ${secondsUntilVote}d';
        final currentTip = _discussionTips[_tipIndex];
        final tieBanner = _buildTieBanner(state, theme);

        // Mode Offline (Pass & Play): tanpa chat.
        if (!state.isOnline) {
          return Scaffold(
            body: SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.gutterLg,
                      AppSpacing.gutterMd,
                      AppSpacing.gutterLg,
                      AppSpacing.gutterSm,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                state.roundNumber > 1
                                    ? 'Ronde ${state.currentMatchNumber}/${state.totalRounds} · Putaran ${state.roundNumber}'
                                    : 'Ronde ${state.currentMatchNumber}/${state.totalRounds}',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: AppColors.onSurfaceVariant,
                                ),
                              ),
                              Text(
                                'Sesi Diskusi',
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (state.useTimer)
                          OutlinedButton.icon(
                            onPressed: _toggleTimer,
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 40),
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.gutterMd,
                              ),
                              side: BorderSide(color: timerColor),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                            icon: Icon(
                              Icons.timer_outlined,
                              size: 18,
                              color: timerColor,
                            ),
                            label: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _formatTimer(_remainingSeconds),
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: timerColor,
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                if (statusIcon != null) ...[
                                  const SizedBox(width: 6),
                                  Icon(statusIcon, size: 18, color: timerColor),
                                ],
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  ?tieBanner,
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        return SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.gutterLg,
                            vertical: AppSpacing.gutterMd,
                          ),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight:
                                  (constraints.maxHeight -
                                          AppSpacing.gutterMd * 2)
                                      .clamp(0, double.infinity),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Wrap(
                                  spacing: AppSpacing.gutterSm,
                                  runSpacing: AppSpacing.gutterSm,
                                  alignment: WrapAlignment.center,
                                  children: alivePlayers.map((player) {
                                    return Container(
                                      padding: const EdgeInsets.fromLTRB(
                                        5,
                                        4,
                                        10,
                                        4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.surfaceContainerLowest,
                                        borderRadius: AppRadii.fullRadius,
                                        border: Border.all(
                                          color: AppColors.outlineVariant,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          PlayerAvatar(
                                            name: player.name,
                                            emoji: player.avatarEmoji,
                                            backgroundColor:
                                                player.avatarColorValue != null
                                                ? Color(
                                                    player.avatarColorValue!,
                                                  )
                                                : AppColors.primary,
                                            foregroundColor:
                                                AppColors.onPrimary,
                                            size: 24,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            player.name,
                                            style: theme.textTheme.bodyMedium
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w600,
                                                  fontSize: 13,
                                                ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }).toList(),
                                ),
                                const SizedBox(height: AppSpacing.gutterXl),
                                SizedBox(
                                  width: double.infinity,
                                  child: Card(
                                    shape: RoundedRectangleBorder(
                                      borderRadius: AppRadii.mdRadius,
                                      side: const BorderSide(
                                        color: AppColors.primary,
                                        width: 1.5,
                                      ),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.all(
                                        AppSpacing.gutterXl,
                                      ),
                                      child: Column(
                                        children: [
                                          Container(
                                            width: 56,
                                            height: 56,
                                            decoration: BoxDecoration(
                                              color: AppColors.primary
                                                  .withValues(alpha: 0.1),
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(
                                              Icons.forum_outlined,
                                              size: 28,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                          const SizedBox(
                                            height: AppSpacing.gutterMd,
                                          ),
                                          Text(
                                            'Beri Petunjuk & Diskusikan',
                                            textAlign: TextAlign.center,
                                            style: theme
                                                .textTheme
                                                .headlineMedium
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w800,
                                                ),
                                          ),
                                          const SizedBox(
                                            height: AppSpacing.gutterSm,
                                          ),
                                          Text(
                                            'Sebutkan 1 petunjuk lisan secara bergantian tanpa membocorkan kata rahasiamu, lalu diskusikan siapa yang paling mencurigakan.',
                                            textAlign: TextAlign.center,
                                            style: theme.textTheme.bodyMedium
                                                ?.copyWith(
                                                  color: AppColors
                                                      .onSurfaceVariant,
                                                  height: 1.4,
                                                ),
                                          ),
                                          const Divider(
                                            height: AppSpacing.gutterXl,
                                          ),
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                isTimerExpired
                                                    ? Icons.timer_off_outlined
                                                    : isOfflinePaused
                                                    ? Icons.pause_circle_outline
                                                    : canVote
                                                    ? Icons.check_circle_outline
                                                    : Icons
                                                          .hourglass_top_rounded,
                                                size: 18,
                                                color:
                                                    (canVote || isTimerExpired)
                                                    ? AppColors.primary
                                                    : AppColors
                                                          .onSurfaceVariant,
                                              ),
                                              const SizedBox(width: 6),
                                              Flexible(
                                                child: Text(
                                                  statusMessage,
                                                  textAlign: TextAlign.center,
                                                  style: theme
                                                      .textTheme
                                                      .bodyMedium
                                                      ?.copyWith(
                                                        color:
                                                            (canVote ||
                                                                isTimerExpired)
                                                            ? AppColors.primary
                                                            : AppColors
                                                                  .onSurfaceVariant,
                                                        fontWeight:
                                                            (canVote ||
                                                                isTimerExpired)
                                                            ? FontWeight.w700
                                                            : FontWeight.w500,
                                                        fontFeatures: const [
                                                          FontFeature.tabularFigures(),
                                                        ],
                                                      ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.gutterLg),
                                Material(
                                  color: AppColors.surfaceContainerLow,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: AppRadii.mdRadius,
                                    side: const BorderSide(
                                      color: AppColors.outlineVariant,
                                    ),
                                  ),
                                  child: InkWell(
                                    borderRadius: AppRadii.mdRadius,
                                    onTap: () => _advanceTip(manual: true),
                                    child: Padding(
                                      padding: const EdgeInsets.all(
                                        AppSpacing.gutterLg,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              const Icon(
                                                Icons.lightbulb_outline,
                                                size: 18,
                                                color: AppColors.tertiary,
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                'Tips Diskusi',
                                                style: theme
                                                    .textTheme
                                                    .labelLarge
                                                    ?.copyWith(
                                                      color: AppColors.tertiary,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                    ),
                                              ),
                                              const Spacer(),
                                              Text(
                                                '${_tipIndex + 1}/${_discussionTips.length} · Ketuk',
                                                style: theme
                                                    .textTheme
                                                    .labelSmall
                                                    ?.copyWith(
                                                      color: AppColors
                                                          .onSurfaceVariant,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      fontFeatures: const [
                                                        FontFeature.tabularFigures(),
                                                      ],
                                                    ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(
                                            height: AppSpacing.gutterSm,
                                          ),
                                          Text(
                                            currentTip,
                                            style: theme.textTheme.bodyMedium
                                                ?.copyWith(
                                                  color: AppColors.onSurface,
                                                  height: 1.4,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  StickyActionBar(
                    primaryButton: FilledButton.icon(
                      onPressed: canVote
                          ? () {
                              _stopClock(notify: false);
                              SfxService.instance.play(SfxCue.subtleTick);
                              cubit.startVoting();
                            }
                          : null,
                      icon: Icon(
                        canVote
                            ? Icons.how_to_vote_outlined
                            : Icons.lock_clock_outlined,
                      ),
                      label: Text(
                        !canVote
                            ? 'Voting Tersedia (${secondsUntilVote}d)'
                            : 'Lanjut ke Voting',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        // Mode Online: chat bertema game dengan giliran bicara + timer per giliran.
        final localPlayer = state.localPlayer;
        final isLocalAlive = localPlayer?.isAlive ?? true;
        final activeSpeaker = state.currentSpeakerId == null
            ? null
            : state.players
                  .where((p) => p.id == state.currentSpeakerId)
                  .firstOrNull;
        final isMyTurn =
            isLocalAlive &&
            (state.turnsComplete ||
                state.currentSpeakerId == null ||
                state.currentSpeakerId == state.localPlayerId);
        final activeSenderId = state.localPlayerId;
        final activeSenderName = alivePlayers
            .where((p) => p.id == activeSenderId)
            .map((p) => p.name)
            .firstOrNull;
        final allPlayerNames = state.players.map((p) => p.name).toList();
        final mentionSuggestions = (_mentionQuery == null || !isMyTurn)
            ? const <Player>[]
            : alivePlayers.where((p) {
                if (p.id == activeSenderId) return false;
                return p.name.toLowerCase().contains(
                  _mentionQuery!.toLowerCase(),
                );
              }).toList();

        return Scaffold(
          backgroundColor: AppColors.surfaceContainerLow,
          body: SafeArea(
            child: Column(
              children: [
                // Header diskusi + Timer
                Container(
                  color: AppColors.surfaceContainerLowest,
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.gutterLg,
                    AppSpacing.gutterSm,
                    AppSpacing.gutterMd,
                    AppSpacing.gutterSm,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.forum_outlined,
                          color: AppColors.primary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.gutterSm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Diskusi · Ronde ${state.currentMatchNumber}/${state.totalRounds}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              alivePlayers.map((p) => p.name).join(', '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (state.useTimer)
                        OutlinedButton.icon(
                          onPressed: canTapTimer ? _toggleTimer : null,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 36),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.gutterSm + 2,
                            ),
                            side: BorderSide(color: timerColor),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          icon: Icon(
                            Icons.timer_outlined,
                            size: 16,
                            color: timerColor,
                          ),
                          label: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _formatTimer(_remainingSeconds),
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: timerColor,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              if (statusIcon != null) ...[
                                const SizedBox(width: 4),
                                Icon(statusIcon, size: 16, color: timerColor),
                              ],
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                // Strip status + tombol konsensus ke voting (bisa ditekan semua pemain hidup)
                Builder(
                  builder: (context) {
                    final aliveConnectedCount = alivePlayers
                        .where((p) => state.isPlayerConnected(p.id))
                        .length;
                    final targetReadyCount = aliveConnectedCount > 0
                        ? aliveConnectedCount
                        : alivePlayers.length;
                    final readyCount = alivePlayers
                        .where(
                          (p) => state.votingReadyPlayerIds.contains(p.id),
                        )
                        .length;
                    final hasPressedVoting = state.hasLocalPlayerPressedVoting;
                    final canPressVoting =
                        (canVote || isTimerExpired) &&
                        isLocalAlive &&
                        !hasPressedVoting;
                    final stripText = readyCount > 0
                        ? '$readyCount/$targetReadyCount pemain siap voting'
                        : statusMessage;

                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.gutterLg,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: (canVote || isTimerExpired)
                            ? AppColors.primary.withValues(alpha: 0.08)
                            : AppColors.surfaceContainer,
                        border: const Border(
                          top: BorderSide(
                            color: AppColors.outlineVariant,
                            width: 0.5,
                          ),
                          bottom: BorderSide(
                            color: AppColors.outlineVariant,
                            width: 0.5,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isTimerExpired
                                ? Icons.timer_off_outlined
                                : readyCount > 0
                                ? Icons.how_to_vote_outlined
                                : canVote
                                ? Icons.check_circle_outline
                                : Icons.hourglass_top_rounded,
                            size: 15,
                            color: (canVote || isTimerExpired)
                                ? AppColors.primary
                                : AppColors.onSurfaceVariant,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              stripText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: (canVote || isTimerExpired)
                                    ? AppColors.primary
                                    : AppColors.onSurfaceVariant,
                                fontWeight: FontWeight.w700,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.gutterSm),
                          FilledButton.icon(
                            onPressed: canPressVoting
                                ? () {
                                    _pendingAutoVoting = false;
                                    SfxService.instance.play(SfxCue.subtleTick);
                                    cubit.startVoting();
                                  }
                                : null,
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 32),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              visualDensity: VisualDensity.compact,
                            ),
                            icon: Icon(
                              !isLocalAlive
                                  ? Icons.block_rounded
                                  : hasPressedVoting
                                  ? Icons.check_circle_outline
                                  : canVote
                                  ? Icons.how_to_vote_outlined
                                  : Icons.lock_clock_outlined,
                              size: 15,
                            ),
                            label: Text(
                              !isLocalAlive
                                  ? 'Tereliminasi'
                                  : !canVote && !isTimerExpired
                                  ? '${secondsUntilVote}d'
                                  : hasPressedVoting
                                  ? 'Siap ($readyCount/$targetReadyCount)'
                                  : 'Voting ($readyCount/$targetReadyCount)',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                ?tieBanner,
                // Banner giliran bicara (Opsi B: bergantian dengan timer pendek)
                if (!state.turnsComplete && activeSpeaker != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.gutterLg,
                      vertical: 7,
                    ),
                    color: isMyTurn
                        ? AppColors.primary
                        : AppColors.surfaceContainerLowest,
                    child: Row(
                      children: [
                        Icon(
                          isMyTurn
                              ? Icons.record_voice_over_outlined
                              : Icons.schedule_rounded,
                          size: 16,
                          color: isMyTurn
                              ? AppColors.onPrimary
                              : AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isMyTurn
                                ? 'Giliranmu memberi 1 petunjuk!'
                                : 'Giliran ${activeSpeaker.name} berbicara...',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: isMyTurn
                                  ? AppColors.onPrimary
                                  : AppColors.onSurface,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: isMyTurn
                                ? Colors.white.withValues(alpha: 0.2)
                                : AppColors.primary.withValues(alpha: 0.1),
                            borderRadius: AppRadii.fullRadius,
                          ),
                          child: Text(
                            '${_turnRemainingSeconds}d',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: isMyTurn
                                  ? AppColors.onPrimary
                                  : AppColors.primary,
                              fontWeight: FontWeight.w800,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else if (state.turnsComplete)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.gutterLg,
                      vertical: 6,
                    ),
                    color: AppColors.surfaceContainerLowest,
                    child: Row(
                      children: [
                        const Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 15,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Semua giliran selesai · Diskusi bebas terbuka',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                // Area Chat bertema Editorial Neo-Flat
                Expanded(
                  child: Container(
                    color: AppColors.background,
                    child: state.chatMessages.isEmpty
                        ? Center(
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.all(
                                AppSpacing.gutterLg,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withValues(
                                        alpha: 0.08,
                                      ),
                                      borderRadius: AppRadii.mdRadius,
                                      border: Border.all(
                                        color: AppColors.primary.withValues(
                                          alpha: 0.2,
                                        ),
                                      ),
                                    ),
                                    child: Text(
                                      state.roundNumber > 1
                                          ? 'Ronde ${state.currentMatchNumber} (Putaran ${state.roundNumber}) dimulai. Tulis 1 petunjuk tanpa membocorkan kata rahasiamu.'
                                          : 'Ronde ${state.currentMatchNumber} dimulai. Tulis 1 petunjuk tanpa membocorkan kata rahasiamu.',
                                      textAlign: TextAlign.center,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: AppColors.primary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.gutterMd),
                                  Material(
                                    color: AppColors.surfaceContainerLowest,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: AppRadii.mdRadius,
                                      side: const BorderSide(
                                        color: AppColors.outlineVariant,
                                      ),
                                    ),
                                    child: InkWell(
                                      borderRadius: AppRadii.mdRadius,
                                      onTap: () => _advanceTip(manual: true),
                                      child: Padding(
                                        padding: const EdgeInsets.all(
                                          AppSpacing.gutterMd,
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                const Icon(
                                                  Icons.lightbulb_outline,
                                                  size: 16,
                                                  color: AppColors.tertiary,
                                                ),
                                                const SizedBox(width: 6),
                                                Text(
                                                  'Tips Diskusi',
                                                  style: theme
                                                      .textTheme
                                                      .labelMedium
                                                      ?.copyWith(
                                                        color:
                                                            AppColors.tertiary,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                      ),
                                                ),
                                                const Spacer(),
                                                Text(
                                                  '${_tipIndex + 1}/${_discussionTips.length} · Ketuk',
                                                  style: theme
                                                      .textTheme
                                                      .labelSmall
                                                      ?.copyWith(
                                                        color: AppColors
                                                            .onSurfaceVariant,
                                                      ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              currentTip,
                                              style: theme.textTheme.bodyMedium
                                                  ?.copyWith(height: 1.35),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : ListView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.gutterMd,
                              vertical: AppSpacing.gutterMd,
                            ),
                            itemCount: state.chatMessages.length + 1,
                            itemBuilder: (context, index) {
                              if (index == 0) {
                                return Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: AppSpacing.gutterMd,
                                  ),
                                  child: Center(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.surfaceContainerLowest,
                                        borderRadius: AppRadii.fullRadius,
                                        border: Border.all(
                                          color: AppColors.outlineVariant,
                                        ),
                                      ),
                                      child: Text(
                                        state.roundNumber > 1
                                            ? 'Ronde ${state.currentMatchNumber} · Putaran ${state.roundNumber}'
                                            : 'Ronde ${state.currentMatchNumber} · Diskusi Terbuka',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              color: AppColors.onSurfaceVariant,
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ),
                                  ),
                                );
                              }

                              final msgIndex = index - 1;
                              final msg = state.chatMessages[msgIndex];
                              final prevMsg = msgIndex > 0
                                  ? state.chatMessages[msgIndex - 1]
                                  : null;
                              final isMe = msg.senderId == activeSenderId;
                              final isFirstInGroup =
                                  prevMsg == null ||
                                  prevMsg.senderId != msg.senderId;

                              return _ChatBubble(
                                message: msg,
                                isMe: isMe,
                                isFirstInGroup: isFirstInGroup,
                                timeLabel: _formatClockTime(msg.timestamp),
                                playerNames: allPlayerNames,
                                currentUserName: activeSenderName,
                              );
                            },
                          ),
                  ),
                ),
                // Bar input pesan
                Container(
                  color: AppColors.surfaceContainerLow,
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.gutterSm,
                    6,
                    AppSpacing.gutterSm,
                    AppSpacing.gutterSm,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (mentionSuggestions.isNotEmpty)
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 6),
                          constraints: const BoxConstraints(maxHeight: 156),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainerLowest,
                            borderRadius: AppRadii.mdRadius,
                            border: Border.all(color: AppColors.outlineVariant),
                          ),
                          child: ListView.separated(
                            shrinkWrap: true,
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            itemCount: mentionSuggestions.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final player = mentionSuggestions[index];
                              return InkWell(
                                onTap: () => _insertMention(player),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  child: Row(
                                    children: [
                                      PlayerAvatar(
                                        name: player.name,
                                        emoji: player.avatarEmoji,
                                        backgroundColor:
                                            player.avatarColorValue != null
                                            ? Color(player.avatarColorValue!)
                                            : AppColors.primary,
                                        foregroundColor: AppColors.onPrimary,
                                        size: 24,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '@${player.name}',
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.onSurface,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Container(
                              decoration: BoxDecoration(
                                color: isMyTurn
                                    ? AppColors.surfaceContainerLowest
                                    : AppColors.surfaceContainer,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: AppColors.outlineVariant,
                                ),
                              ),
                              child: TextField(
                                controller: _messageController,
                                enabled: isMyTurn,
                                minLines: 1,
                                maxLines: 4,
                                textInputAction: TextInputAction.send,
                                onSubmitted: (_) => _handleSend(state),
                                decoration: InputDecoration(
                                  hintText: !isLocalAlive
                                      ? 'Kamu sudah tereliminasi'
                                      : !isMyTurn
                                      ? 'Menunggu giliran ${activeSpeaker?.name ?? "pemain lain"}...'
                                      : 'Ketik pesan atau @nama...',
                                  border: InputBorder.none,
                                  isDense: true,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 11,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 44,
                            height: 44,
                            child: FilledButton(
                              onPressed: isMyTurn
                                  ? () => _handleSend(state)
                                  : null,
                              style: FilledButton.styleFrom(
                                padding: EdgeInsets.zero,
                                shape: const CircleBorder(),
                                backgroundColor: AppColors.primary,
                              ),
                              child: const Icon(
                                Icons.send_rounded,
                                size: 20,
                                color: AppColors.onPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ChatBubble extends StatelessWidget {
  final ChatMessage message;
  final bool isMe;
  final bool isFirstInGroup;
  final String timeLabel;
  final List<String> playerNames;
  final String? currentUserName;

  const _ChatBubble({
    required this.message,
    required this.isMe,
    required this.isFirstInGroup,
    required this.timeLabel,
    required this.playerNames,
    this.currentUserName,
  });

  bool _mentionsCurrentUser() {
    if (isMe || currentUserName == null || currentUserName!.isEmpty) {
      return false;
    }
    final pattern = RegExp(
      '@${RegExp.escape(currentUserName!)}(?=\\s|\$|[.,!?;:])',
      caseSensitive: false,
    );
    return pattern.hasMatch(message.text);
  }

  List<InlineSpan> _buildMessageSpans(
    TextStyle baseStyle,
    TextStyle mentionStyle,
  ) {
    final sortedNames = playerNames
        .where((n) => n.trim().isNotEmpty)
        .toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    if (sortedNames.isEmpty) {
      return [TextSpan(text: message.text, style: baseStyle)];
    }

    final escaped = sortedNames.map(RegExp.escape).join('|');
    final regex = RegExp('@($escaped)(?=\\s|\$|[.,!?;:])', caseSensitive: false);
    final spans = <InlineSpan>[];
    var lastEnd = 0;

    for (final match in regex.allMatches(message.text)) {
      if (match.start > lastEnd) {
        spans.add(
          TextSpan(
            text: message.text.substring(lastEnd, match.start),
            style: baseStyle,
          ),
        );
      }
      spans.add(TextSpan(text: match.group(0), style: mentionStyle));
      lastEnd = match.end;
    }

    if (lastEnd < message.text.length) {
      spans.add(
        TextSpan(text: message.text.substring(lastEnd), style: baseStyle),
      );
    }

    return spans.isEmpty
        ? [TextSpan(text: message.text, style: baseStyle)]
        : spans;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final senderColor = message.senderAvatarColorValue != null
        ? Color(message.senderAvatarColorValue!)
        : AppColors.primary;
    final mentionsMe = _mentionsCurrentUser();

    final bubbleColor = isMe
        ? AppColors.primary
        : mentionsMe
        ? AppColors.primary.withValues(alpha: 0.06)
        : AppColors.surfaceContainerLowest;
    final textColor = isMe ? AppColors.onPrimary : AppColors.onSurface;
    final timeColor = isMe
        ? AppColors.onPrimary.withValues(alpha: 0.78)
        : AppColors.onSurfaceVariant;
    final baseStyle = (theme.textTheme.bodyMedium ?? const TextStyle())
        .copyWith(color: textColor, height: 1.35);
    final mentionStyle = baseStyle.copyWith(
      fontWeight: FontWeight.w800,
      color: isMe ? AppColors.onPrimary : AppColors.primary,
      backgroundColor: isMe
          ? Colors.white.withValues(alpha: 0.18)
          : AppColors.primary.withValues(alpha: 0.12),
    );

    final borderRadius = BorderRadius.only(
      topLeft: Radius.circular(!isMe && isFirstInGroup ? 4 : 14),
      topRight: Radius.circular(isMe && isFirstInGroup ? 4 : 14),
      bottomLeft: const Radius.circular(14),
      bottomRight: const Radius.circular(14),
    );

    return Padding(
      padding: EdgeInsets.only(top: isFirstInGroup ? 10 : 3, bottom: 2),
      child: Row(
        mainAxisAlignment:
            isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isMe) ...[
            SizedBox(
              width: 30,
              child: isFirstInGroup
                  ? PlayerAvatar(
                      name: message.senderName,
                      emoji: message.senderAvatarEmoji,
                      backgroundColor: senderColor,
                      foregroundColor: AppColors.onPrimary,
                      size: 28,
                    )
                  : null,
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.74,
              ),
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 7),
                decoration: BoxDecoration(
                  color: bubbleColor,
                  borderRadius: borderRadius,
                  border: isMe
                      ? null
                      : Border.all(
                          color: mentionsMe
                              ? AppColors.primary
                              : AppColors.outlineVariant,
                          width: mentionsMe ? 1.5 : 1,
                        ),
                ),
                child: Column(
                  crossAxisAlignment: isMe
                      ? CrossAxisAlignment.end
                      : CrossAxisAlignment.start,
                  children: [
                    if (!isMe && isFirstInGroup)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(
                          message.senderName,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: senderColor,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    Wrap(
                      alignment: isMe
                          ? WrapAlignment.end
                          : WrapAlignment.start,
                      crossAxisAlignment: WrapCrossAlignment.end,
                      spacing: 8,
                      children: [
                        RichText(
                          text: TextSpan(
                            children: _buildMessageSpans(
                              baseStyle,
                              mentionStyle,
                            ),
                          ),
                        ),
                        Text(
                          timeLabel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: timeColor,
                            fontSize: 10,
                            fontFeatures: const [
                              FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
