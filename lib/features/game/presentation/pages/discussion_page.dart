import 'dart:async';

import 'package:bindala_undercover/core/services/sfx_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/round_phase.dart';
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

  Timer? _clockTimer;
  Timer? _tipTimer;

  DateTime? _segmentStartedAt;
  int _elapsedBeforeSegmentMs = 0;
  int _elapsedSeconds = 0;
  int _remainingSeconds = _defaultSeconds;
  bool _isRunning = false;
  bool _countdownPlayed = false;

  late int _trackedRound;
  int _tipIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final state = context.read<GameCubit>().state;
    _trackedRound = state.roundNumber;
    if (state.phase == RoundPhase.discussion) {
      _startClock(reset: true, notify: false);
      _startTipTimer();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopClock(notify: false);
    _tipTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _isRunning) {
      _syncClock();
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
        _elapsedSeconds = nextElapsed;
        _remainingSeconds = 0;
        _isRunning = false;
      });
      if (!state.isOnline || state.isHost) {
        _forceEnterVoting();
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

  void _handleStateSync(GameState state) {
    if (state.phase != RoundPhase.discussion) {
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
      _startClock(reset: false);
    }
  }

  void _toggleTimer() {
    SfxService.instance.play(SfxCue.subtleTick);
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocConsumer<GameCubit, GameState>(
      listenWhen: (prev, curr) =>
          prev.roundNumber != curr.roundNumber ||
          prev.useTimer != curr.useTimer ||
          prev.phase != curr.phase,
      listener: (context, state) => _handleStateSync(state),
      builder: (context, state) {
        final cubit = context.read<GameCubit>();
        final alivePlayers = state.alivePlayers;

        if (alivePlayers.isEmpty) {
          return const Scaffold(
            body: Center(child: Text('Tidak ada pemain aktif.')),
          );
        }

        final secondsUntilVote = (_minDiscussionSeconds - _elapsedSeconds)
            .clamp(0, _minDiscussionSeconds);
        final canVote = secondsUntilVote == 0;
        final isWarning = state.useTimer && _remainingSeconds <= 10;
        final timerColor = isWarning ? AppColors.error : AppColors.primary;
        final statusIcon = _remainingSeconds <= 0
            ? Icons.refresh
            : (_isRunning ? Icons.pause : Icons.play_arrow);
        final currentTip = _discussionTips[_tipIndex];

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
                              'Ronde ${state.roundNumber}',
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
                          onPressed: state.isOnline ? null : _toggleTimer,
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
                              const SizedBox(width: 6),
                              Icon(statusIcon, size: 18, color: timerColor),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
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
                        // Daftar pemain aktif
                        Wrap(
                          spacing: AppSpacing.gutterSm,
                          runSpacing: AppSpacing.gutterSm,
                          alignment: WrapAlignment.center,
                          children: alivePlayers.map((player) {
                            return Container(
                              padding: const EdgeInsets.fromLTRB(5, 4, 10, 4),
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
                                        ? Color(player.avatarColorValue!)
                                        : AppColors.primary,
                                    foregroundColor: AppColors.onPrimary,
                                    size: 24,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    player.name,
                                    style: theme.textTheme.bodyMedium?.copyWith(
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
                        // Kartu fokus diskusi (statis)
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
                                      color: AppColors.primary.withValues(
                                        alpha: 0.1,
                                      ),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.forum_outlined,
                                      size: 28,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.gutterMd),
                                  Text(
                                    'Beri Petunjuk & Diskusikan',
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.headlineMedium
                                        ?.copyWith(fontWeight: FontWeight.w800),
                                  ),
                                  const SizedBox(height: AppSpacing.gutterSm),
                                  Text(
                                    'Sebutkan 1 petunjuk lisan secara bergantian tanpa membocorkan kata rahasiamu, lalu diskusikan siapa yang paling mencurigakan.',
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: AppColors.onSurfaceVariant,
                                      height: 1.4,
                                    ),
                                  ),
                                  const Divider(height: AppSpacing.gutterXl),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        _isRunning
                                            ? (canVote
                                                  ? Icons.check_circle_outline
                                                  : Icons.hourglass_top_rounded)
                                            : Icons.pause_circle_outline,
                                        size: 18,
                                        color: canVote
                                            ? AppColors.primary
                                            : AppColors.onSurfaceVariant,
                                      ),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          !_isRunning
                                              ? 'Diskusi dijeda. Ketuk timer untuk lanjut.'
                                              : canVote
                                              ? 'Voting sudah terbuka! Kalian bisa lanjut kapan saja.'
                                              : 'Voting terbuka dalam $secondsUntilVote detik lagi.',
                                          textAlign: TextAlign.center,
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                                color: canVote
                                                    ? AppColors.primary
                                                    : AppColors
                                                          .onSurfaceVariant,
                                                fontWeight: canVote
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
                        // Kartu Tips Bermain (berganti otomatis & interaktif saat diketuk)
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
                                crossAxisAlignment: CrossAxisAlignment.start,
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
                                        style: theme.textTheme.labelLarge
                                            ?.copyWith(
                                              color: AppColors.tertiary,
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                                      const Spacer(),
                                      Text(
                                        '${_tipIndex + 1}/${_discussionTips.length} · Ketuk',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              color: AppColors.onSurfaceVariant,
                                              fontWeight: FontWeight.w600,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppSpacing.gutterSm),
                                  AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 280),
                                    switchInCurve: Curves.easeOutCubic,
                                    switchOutCurve: Curves.easeInCubic,
                                    transitionBuilder: (child, animation) {
                                      return FadeTransition(
                                        opacity: animation,
                                        child: SlideTransition(
                                          position: Tween<Offset>(
                                            begin: const Offset(0, 0.12),
                                            end: Offset.zero,
                                          ).animate(animation),
                                          child: child,
                                        ),
                                      );
                                    },
                                    child: SizedBox(
                                      key: ValueKey('tip_$_tipIndex'),
                                      width: double.infinity,
                                      child: Text(
                                        currentTip,
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                              color: AppColors.onSurface,
                                              height: 1.4,
                                            ),
                                      ),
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
                    onPressed: (canVote && (!state.isOnline || state.isHost))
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
                          : (state.isOnline && !state.isHost)
                          ? 'Menunggu Host Mulai Voting...'
                          : 'Lanjut ke Voting',
                    ),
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
