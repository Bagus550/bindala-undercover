import 'dart:async';

import 'package:bindala_undercover/core/services/sfx_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/player.dart';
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

  Timer? _timer;
  DateTime? _endTime;
  int _remainingSeconds = _defaultSeconds;
  bool _isRunning = false;

  late int _trackedRound;
  int _turnIndex = 0;
  int _completedRounds = 0;
  int _turnSequence = 0; // Naik terus tiap ganti giliran/putaran

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final state = context.read<GameCubit>().state;
    _trackedRound = state.roundNumber;
    if (state.useTimer && state.phase == RoundPhase.discussion) {
      _startTimer(resetDuration: true, notify: false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopTimer(notify: false);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _isRunning) {
      _syncRemainingFromClock();
    }
  }

  void _stopTimer({bool notify = true}) {
    _timer?.cancel();
    _timer = null;
    _endTime = null;
    _isRunning = false;
    if (notify && mounted) {
      setState(() {});
    }
  }

  void _handleTimerTick(int remainingSeconds) {
    if (remainingSeconds == 10) {
      SfxService.instance.play(SfxCue.countdown);
    }
  }

  void _forceEnterVoting() {
    SfxService.instance.stop();
    if (!mounted) return;
    context.read<GameCubit>().startVoting();
  }

  void _syncRemainingFromClock() {
    if (!mounted || !_isRunning || _endTime == null) return;

    final remainingMs = _endTime!.difference(DateTime.now()).inMilliseconds;
    final nextRemaining = remainingMs <= 0
        ? 0
        : (remainingMs / 1000).ceil().clamp(0, _defaultSeconds);

    if (nextRemaining == _remainingSeconds) return;

    if (nextRemaining <= 0) {
      _timer?.cancel();
      _timer = null;
      _endTime = null;
      setState(() {
        _remainingSeconds = 0;
        _isRunning = false;
      });
      _forceEnterVoting();
    } else {
      setState(() => _remainingSeconds = nextRemaining);
      _handleTimerTick(nextRemaining);
    }
  }

  void _startTimer({bool resetDuration = false, bool notify = true}) {
    _timer?.cancel();
    if (resetDuration) {
      _remainingSeconds = _defaultSeconds;
    }
    if (_remainingSeconds <= 0) {
      _isRunning = false;
      _endTime = null;
      if (notify && mounted) {
        setState(() {});
      }
      return;
    }

    _isRunning = true;
    _endTime = DateTime.now().add(Duration(seconds: _remainingSeconds));
    if (notify && mounted) {
      setState(() {});
    }

    _timer = Timer.periodic(
      const Duration(milliseconds: 250),
      (_) => _syncRemainingFromClock(),
    );
  }

  void _handleStateSync(GameState state) {
    if (state.phase != RoundPhase.discussion) {
      _stopTimer();
      return;
    }

    final roundChanged = _trackedRound != state.roundNumber;
    if (roundChanged) {
      _trackedRound = state.roundNumber;
      setState(() {
        _turnIndex = 0;
        _completedRounds = 0;
        _turnSequence += 1;
      });
      if (state.useTimer) {
        _startTimer(resetDuration: true);
      } else {
        _stopTimer(notify: false);
        setState(() => _remainingSeconds = _defaultSeconds);
      }
      return;
    }

    if (!state.useTimer) {
      _stopTimer(notify: false);
      SfxService.instance.stop();
      setState(() => _remainingSeconds = _defaultSeconds);
    } else if (!_isRunning && _timer == null) {
      _startTimer(resetDuration: _remainingSeconds <= 0);
    }
  }

  void _toggleTimer() {
    SfxService.instance.play(SfxCue.subtleTick);
    if (_isRunning) {
      _stopTimer();
      return;
    }

    _startTimer(resetDuration: _remainingSeconds <= 0);
  }

  void _advanceTurn(List<Player> alivePlayers) {
    if (alivePlayers.isEmpty) return;

    final nextIndex = _turnIndex + 1;
    final wrapped = nextIndex >= alivePlayers.length;

    setState(() {
      _turnIndex = wrapped ? 0 : nextIndex;
      _turnSequence += 1;
      if (wrapped) {
        _completedRounds += 1;
      }
    });

    SfxService.instance.play(SfxCue.cardFlip);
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

        final safeIndex = _turnIndex.clamp(0, alivePlayers.length - 1);
        final activePlayer = alivePlayers[safeIndex];
        final nextPlayer = alivePlayers[(safeIndex + 1) % alivePlayers.length];
        final canVote = _completedRounds >= 1;
        final turnKey = ValueKey(
          'r${state.roundNumber}_s${_turnSequence}_${activePlayer.id}',
        );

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
                              'Petunjuk & Diskusi',
                              style: theme.textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (state.useTimer)
                        Builder(
                          builder: (context) {
                            final isWarning = _remainingSeconds <= 10;
                            final timerColor = isWarning
                                ? AppColors.error
                                : AppColors.primary;
                            final statusIcon = _remainingSeconds <= 0
                                ? Icons.refresh
                                : (_isRunning ? Icons.pause : Icons.play_arrow);

                            return OutlinedButton.icon(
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
                                  const SizedBox(width: 6),
                                  Icon(
                                    statusIcon,
                                    size: 18,
                                    color: timerColor,
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.gutterLg,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          switchInCurve: Curves.easeOutBack,
                          switchOutCurve: Curves.easeInCubic,
                          transitionBuilder: (child, animation) {
                            return FadeTransition(
                              opacity: animation,
                              child: ScaleTransition(
                                scale: Tween<double>(
                                  begin: 0.86,
                                  end: 1.0,
                                ).animate(animation),
                                child: child,
                              ),
                            );
                          },
                          child: Column(
                            key: ValueKey('header_$turnKey'),
                            children: [
                              PlayerAvatar(
                                name: activePlayer.name,
                                backgroundColor: AppColors.primary,
                                foregroundColor: AppColors.onPrimary,
                                size: 64,
                              ),
                              const SizedBox(height: AppSpacing.gutterMd),
                              Text(
                                activePlayer.name,
                                style: theme.textTheme.headlineLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Giliran ${safeIndex + 1} dari ${alivePlayers.length}',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: AppColors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.gutterXl),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 320),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          layoutBuilder: (currentChild, previousChildren) {
                            return Stack(
                              alignment: Alignment.center,
                              children: [...previousChildren, ?currentChild],
                            );
                          },
                          transitionBuilder: (child, animation) {
                            final isIncoming = child.key == turnKey;
                            final slideTween = isIncoming
                                ? Tween<Offset>(
                                    begin: const Offset(0.14, 0),
                                    end: Offset.zero,
                                  )
                                : Tween<Offset>(
                                    begin: Offset.zero,
                                    end: const Offset(-0.14, 0),
                                  );
                            return FadeTransition(
                              opacity: animation,
                              child: SlideTransition(
                                position: slideTween.animate(animation),
                                child: child,
                              ),
                            );
                          },
                          child: SizedBox(
                            key: turnKey,
                            width: double.infinity,
                            child: Card(
                              shape: RoundedRectangleBorder(
                                borderRadius: AppRadii.mdRadius,
                                side: const BorderSide(
                                  color: AppColors.primary,
                                  width: 1.25,
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(
                                  AppSpacing.gutterXl,
                                ),
                                child: Column(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.primaryContainer,
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                      child: Text(
                                        'Giliran Memberi Petunjuk',
                                        style: theme.textTheme.labelLarge
                                            ?.copyWith(
                                              color:
                                                  AppColors.onPrimaryContainer,
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ),
                                    const Divider(height: AppSpacing.gutterXl),
                                    const Icon(
                                      Icons.record_voice_over_outlined,
                                      size: 34,
                                      color: AppColors.primary,
                                    ),
                                    const SizedBox(height: AppSpacing.gutterMd),
                                    Text(
                                      'Sebutkan 1 petunjuk\nverbal secara lisan',
                                      textAlign: TextAlign.center,
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                    const Divider(height: AppSpacing.gutterXl),
                                    RichText(
                                      textAlign: TextAlign.center,
                                      text: TextSpan(
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                              color: AppColors.onSurfaceVariant,
                                            ),
                                        children: [
                                          const TextSpan(
                                            text: 'Jangan sebut kata rahasiamu secara langsung. Setelah selesai berbicara, ketuk tombol di bawah lalu oper HP ke ',
                                          ),
                                          TextSpan(
                                            text: nextPlayer.name,
                                            style: const TextStyle(
                                              color: AppColors.onSurface,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const TextSpan(text: '.'),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.gutterMd),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          child: Text(
                            key: ValueKey('status_$_completedRounds'),
                            canVote
                                ? 'Putaran selesai ($_completedRounds×). Siap voting atau lanjut putaran.'
                                : 'Selesaikan minimal 1 putaran penuh sebelum voting.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: canVote
                                  ? AppColors.primary
                                  : AppColors.onSurfaceVariant,
                              fontWeight: canVote
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                StickyActionBar(
                  primaryButton: FilledButton.icon(
                    onPressed: () => _advanceTurn(alivePlayers),
                    icon: const Icon(Icons.arrow_forward),
                    label: const Text('Lanjut ke Pemain Selanjutnya'),
                  ),
                  secondaryButton: OutlinedButton.icon(
                    onPressed: canVote
                        ? () {
                            _stopTimer(notify: false);
                            SfxService.instance.play(SfxCue.subtleTick);
                            cubit.startVoting();
                          }
                        : null,

                    icon: const Icon(Icons.how_to_vote_outlined),
                    label: const Text('Lanjut ke Voting'),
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
