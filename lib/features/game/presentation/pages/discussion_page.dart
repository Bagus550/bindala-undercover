import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/player.dart';
import '../bloc/game_cubit.dart';
import '../bloc/game_state.dart';
import '../widgets/player_avatar.dart';
import '../widgets/sticky_action_bar.dart';

class DiscussionPage extends StatefulWidget {
  const DiscussionPage({super.key});

  @override
  State<DiscussionPage> createState() => _DiscussionPageState();
}

class _DiscussionPageState extends State<DiscussionPage> {
  static const int _defaultSeconds = 120;

  Timer? _timer;
  int _remainingSeconds = _defaultSeconds;
  bool _isRunning = false;

  int _trackedRound = -1;
  bool? _trackedUseTimer;
  int _turnIndex = 0;
  int _completedRounds = 0;
  int _turnSequence = 0; // Naik terus tiap ganti giliran/putaran

  @override
  void dispose() {
    _stopTimer();
    super.dispose();
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
    _isRunning = false;
  }

  void _startTimer({bool resetDuration = false}) {
    _timer?.cancel();
    if (resetDuration) {
      _remainingSeconds = _defaultSeconds;
    }
    if (_remainingSeconds <= 0) {
      _isRunning = false;
      return;
    }

    _isRunning = true;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        timer.cancel();
        _timer = null;
        setState(() {
          _remainingSeconds = 0;
          _isRunning = false;
        });
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  void _syncRoundAndTimer(int roundNumber, bool useTimer) {
    final roundChanged = _trackedRound != roundNumber;
    final timerModeChanged = _trackedUseTimer != useTimer;

    if (!roundChanged && !timerModeChanged) return;

    final previousRound = _trackedRound;
    _trackedRound = roundNumber;
    _trackedUseTimer = useTimer;

    if (roundChanged) {
      _turnIndex = 0;
      _completedRounds = 0;
      _turnSequence += 1;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!useTimer) {
        _stopTimer();
        setState(() => _remainingSeconds = _defaultSeconds);
        return;
      }

      final shouldReset =
          previousRound != roundNumber || _remainingSeconds <= 0;
      setState(() {
        if (shouldReset) {
          _remainingSeconds = _defaultSeconds;
        }
      });
      _startTimer(resetDuration: shouldReset);
    });
  }

  void _toggleTimer() {
    if (_isRunning) {
      _stopTimer();
      setState(() {});
      return;
    }

    setState(() {
      if (_remainingSeconds <= 0) {
        _remainingSeconds = _defaultSeconds;
      }
    });
    _startTimer();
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
  }

  String _formatTimer(int seconds) {
    final mins = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocBuilder<GameCubit, GameState>(
      builder: (context, state) {
        final cubit = context.read<GameCubit>();
        final alivePlayers = state.alivePlayers;
        _syncRoundAndTimer(state.roundNumber, state.useTimer);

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
                        OutlinedButton.icon(
                          onPressed: _toggleTimer,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 40),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.gutterMd,
                            ),
                            side: const BorderSide(color: AppColors.primary),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          icon: const Icon(
                            Icons.timer_outlined,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          label: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _formatTimer(_remainingSeconds),
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                _isRunning ? Icons.pause : Icons.play_arrow,
                                size: 18,
                                color: AppColors.primary,
                              ),
                            ],
                          ),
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
                            _stopTimer();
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
