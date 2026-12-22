import 'dart:async';

import 'package:bindala_undercover/core/services/sfx_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/chat_message.dart';
import '../../domain/entities/player.dart';
import '../../domain/entities/player_session_models.dart';
import '../../domain/entities/round_phase.dart';
import '../bloc/game_cubit.dart';
import '../bloc/game_state.dart';
import '../widgets/player_avatar.dart';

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
  bool _isRunning = false;
  bool _countdownPlayed = false;
  bool _pendingAutoVoting = false;

  late int _trackedRound;
  int _tipIndex = 0;
  String? _selectedSenderId;
  int _lastMessageCount = 0;
  String? _mentionQuery;
  int _mentionStartIndex = -1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final state = context.read<GameCubit>().state;
    _trackedRound = state.roundNumber;
    _lastMessageCount = state.chatMessages.length;
    if (state.alivePlayers.isNotEmpty) {
      _selectedSenderId = state.isOnline
          ? state.localPlayerId
          : state.alivePlayers.first.id;
    }
    if (state.phase == RoundPhase.discussion) {
      _startClock(reset: true, notify: false);
      _startTipTimer();
    }
    _messageController.addListener(_updateMentionState);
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

    if (nextElapsed != _elapsedSeconds || nextRemaining != _remainingSeconds) {
      setState(() {
        _elapsedSeconds = nextElapsed;
        _remainingSeconds = nextRemaining;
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

    // Pastikan '@' berada di awal pesan atau didahului spasi/baris baru.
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
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    final senderId = state.isOnline ? state.localPlayerId : _selectedSenderId;
    context.read<GameCubit>().sendChatMessage(text, senderId: senderId);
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

        if (!state.isOnline &&
            (_selectedSenderId == null ||
                !alivePlayers.any((p) => p.id == _selectedSenderId))) {
          _selectedSenderId = alivePlayers.first.id;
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
        final activeSenderId = state.isOnline
            ? state.localPlayerId
            : _selectedSenderId;
        final activeSenderName = alivePlayers
            .where((p) => p.id == activeSenderId)
            .map((p) => p.name)
            .firstOrNull;
        final allPlayerNames = state.players.map((p) => p.name).toList();
        final mentionSuggestions = _mentionQuery == null
            ? const <Player>[]
            : alivePlayers.where((p) {
                if (state.isOnline && p.id == activeSenderId) return false;
                return p.name.toLowerCase().contains(
                  _mentionQuery!.toLowerCase(),
                );
              }).toList();

        return Scaffold(
          backgroundColor: AppColors.surfaceContainerLow,
          body: SafeArea(
            child: Column(
              children: [
                // Header ala grup WhatsApp + Timer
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
                // Strip status + tombol cepat ke voting
                Container(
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
                      top: BorderSide(color: AppColors.outlineVariant, width: 0.5),
                      bottom: BorderSide(color: AppColors.outlineVariant, width: 0.5),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isTimerExpired
                            ? Icons.timer_off_outlined
                            : isOfflinePaused
                            ? Icons.pause_circle_outline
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
                          statusMessage,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: (canVote || isTimerExpired)
                                ? AppColors.primary
                                : AppColors.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.gutterSm),
                      FilledButton.icon(
                        onPressed:
                            (canVote && (!state.isOnline || state.isHost))
                            ? () {
                                if (!state.isOnline) {
                                  _stopClock(notify: false);
                                }
                                _pendingAutoVoting = false;
                                SfxService.instance.play(SfxCue.subtleTick);
                                cubit.startVoting();
                              }
                            : null,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 32),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: Icon(
                          canVote
                              ? Icons.how_to_vote_outlined
                              : Icons.lock_clock_outlined,
                          size: 15,
                        ),
                        label: Text(
                          !canVote
                              ? '${secondsUntilVote}d'
                              : (state.isOnline && !state.isHost)
                              ? 'Tunggu Host'
                              : 'Voting',
                          style: const TextStyle(fontSize: 12),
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
                              padding: const EdgeInsets.all(AppSpacing.gutterLg),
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
                // Bar input pesan ala WhatsApp (+ pemilih pengirim saat Pass & Play)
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
                      if (mentionSuggestions.isNotEmpty) ...[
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
                      ],
                      if (!state.isOnline)
                        SizedBox(
                          height: 36,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            itemCount: alivePlayers.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 6),
                            itemBuilder: (context, index) {
                              final player = alivePlayers[index];
                              final selected = player.id == _selectedSenderId;
                              return _SenderChip(
                                player: player,
                                selected: selected,
                                onTap: () {
                                  SfxService.instance.play(SfxCue.subtleTick);
                                  setState(() {
                                    _selectedSenderId = player.id;
                                  });
                                },
                              );
                            },
                          ),
                        ),
                      if (!state.isOnline) const SizedBox(height: 6),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Container(
                              decoration: BoxDecoration(
                                color: AppColors.surfaceContainerLowest,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: AppColors.outlineVariant,
                                ),
                              ),
                              child: TextField(
                                controller: _messageController,
                                minLines: 1,
                                maxLines: 4,
                                textInputAction: TextInputAction.send,
                                onSubmitted: (_) => _handleSend(state),
                                decoration: const InputDecoration(
                                  hintText: 'Ketik pesan atau @nama...',
                                  border: InputBorder.none,
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(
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
                              onPressed: () => _handleSend(state),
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

class _SenderChip extends StatelessWidget {
  final Player player;
  final bool selected;
  final VoidCallback onTap;

  const _SenderChip({
    required this.player,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: selected ? AppColors.primary : AppColors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.fullRadius,
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.outlineVariant,
        ),
      ),
      child: InkWell(
        borderRadius: AppRadii.fullRadius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 3, 10, 3),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              PlayerAvatar(
                name: player.name,
                emoji: player.avatarEmoji,
                backgroundColor: player.avatarColorValue != null
                    ? Color(player.avatarColorValue!)
                    : AppColors.primary,
                foregroundColor: AppColors.onPrimary,
                size: 22,
              ),
              const SizedBox(width: 6),
              Text(
                player.name,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: selected ? AppColors.onPrimary : AppColors.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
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
      spans.add(
        TextSpan(text: match.group(0), style: mentionStyle),
      );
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
