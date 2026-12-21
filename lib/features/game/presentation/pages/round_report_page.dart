import 'dart:math';

import 'package:bindala_undercover/core/services/sfx_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/player.dart';
import '../../domain/entities/role_type.dart';
import '../bloc/game_cubit.dart';
import '../bloc/game_state.dart';
import '../widgets/game_page_header.dart';
import '../widgets/player_avatar.dart';
import '../widgets/role_badge.dart';
import '../widgets/sticky_action_bar.dart';

class RoundReportPage extends StatefulWidget {
  const RoundReportPage({super.key});

  @override
  State<RoundReportPage> createState() => _RoundReportPageState();
}

class _RoundReportPageState extends State<RoundReportPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _confettiController;
  late final List<_ConfettiParticle> _particles;

  @override
  void initState() {
    super.initState();
    _confettiController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3400),
    )..forward();

    final rng = Random();
    const palette = [
      AppColors.primary,
      AppColors.secondary,
      AppColors.tertiary,
      Color(0xFFF59E0B),
      Color(0xFF10B981),
      Color(0xFF3B82F6),
    ];
    _particles = List.generate(70, (index) {
      return _ConfettiParticle(
        xFraction: rng.nextDouble(),
        startDelay: rng.nextDouble() * 0.25,
        speed: 0.65 + rng.nextDouble() * 0.65,
        size: 6 + rng.nextDouble() * 6,
        swayAmplitude: 14 + rng.nextDouble() * 24,
        swayFrequency: 2 + rng.nextDouble() * 3,
        rotationSpeed: (rng.nextDouble() - 0.5) * 10,
        color: palette[index % palette.length],
        isCircle: index % 4 == 0,
      );
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final winner = context.read<GameCubit>().state.winner ?? RoleType.civilian;
      if (winner == RoleType.civilian) {
        SfxService.instance.play(SfxCue.childrenYay);
      } else {
        SfxService.instance.play(SfxCue.fah);
      }
    });
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocBuilder<GameCubit, GameState>(
      builder: (context, state) {
        final cubit = context.read<GameCubit>();
        final eliminated = state.lastEliminatedPlayer;
        final winner = state.winner ?? RoleType.civilian;

        final civilians =
            state.players.where((p) => p.role == RoleType.civilian).toList();
        final undercovers =
            state.players.where((p) => p.role == RoleType.undercover).toList();
        final mrWhites =
            state.players.where((p) => p.role == RoleType.mrWhite).toList();

        final (winnerTitle, winnerSubtitle, winnerColor) = switch (winner) {
          RoleType.civilian => (
              'Civilian Menang',
              'Seluruh penyusup Undercover dan Mr. White berhasil ditemukan dan dieliminasi dari permainan.',
              AppColors.primary,
            ),
          RoleType.undercover => (
              'Undercover Menang',
              'Undercover berhasil bertahan hingga jumlah pemain menyusut dan menguasai ronde.',
              AppColors.error,
            ),
          RoleType.mrWhite => (
              'Mr. White Menang',
              'Mr. White berhasil menebak kata rahasia Civilian dengan tepat.',
              AppColors.tertiary,
            ),
        };

        return Scaffold(
          body: Stack(
            children: [
              SafeArea(
                child: Column(
                  children: [
                GamePageHeader(
                  eyebrow: 'Hasil Akhir Permainan',
                  title: 'Laporan Ronde',
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppColors.outlineVariant),
                    ),
                    child: Text(
                      'Ronde ${state.roundNumber}',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(AppSpacing.gutterLg),
                    children: [
                      if (eliminated != null) ...[
                        _EliminatedPlayerCard(player: eliminated),
                        const SizedBox(height: AppSpacing.gutterLg),
                      ],
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppSpacing.gutterXl),
                        decoration: BoxDecoration(
                          color: winnerColor,
                          borderRadius: AppRadii.mdRadius,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    'Pemenang',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const Icon(
                                  Icons.emoji_events_outlined,
                                  color: Colors.white,
                                  size: 26,
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.gutterMd),
                            Text(
                              winnerTitle,
                              style: theme.textTheme.headlineLarge?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              winnerSubtitle,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: Colors.white.withValues(alpha: 0.9),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.gutterXl),
                      Text(
                        'Ringkasan Kata & Role',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.gutterSm),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.gutterLg),
                          child: Column(
                            children: [
                              _RoleSummaryTile(
                                roleLabel:
                                    'Civilian (${civilians.length} Pemain)',
                                wordLabel:
                                    state.activeWordPair?.civilian ?? '-',
                                playersLabel: _joinNames(civilians),
                                accentColor: AppColors.primary,
                              ),
                              const Divider(height: AppSpacing.gutterXl),
                              _RoleSummaryTile(
                                roleLabel:
                                    'Undercover (${undercovers.length} Pemain)',
                                wordLabel:
                                    state.activeWordPair?.undercover ?? '-',
                                playersLabel: _joinNames(undercovers),
                                accentColor: AppColors.error,
                              ),
                              const Divider(height: AppSpacing.gutterXl),
                              _RoleSummaryTile(
                                roleLabel:
                                    'Mr. White (${mrWhites.length} Pemain)',
                                wordLabel: 'Tanpa Kata',
                                playersLabel: _joinNames(mrWhites),
                                accentColor: AppColors.tertiary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                StickyActionBar(
                  primaryButton: FilledButton.icon(
                    onPressed: (state.isLoading || (state.isOnline && !state.isHost))
                        ? null
                        : () {
                            SfxService.instance.play(SfxCue.subtleTick);
                            cubit.rematchSamePlayers();
                          },
                    icon: const Icon(Icons.refresh),
                    label: Text(
                      (state.isOnline && !state.isHost)
                          ? 'Menunggu Host Memulai...'
                          : 'Main Ronde Baru',
                    ),
                  ),
                  secondaryButton: OutlinedButton(
                    onPressed: state.isLoading
                        ? null
                        : () {
                            SfxService.instance.play(SfxCue.subtleTick);
                            cubit.returnToLobby();
                          },
                    child: Text(
                      state.isOnline ? 'Keluar dari Room' : 'Ubah Pemain di Lobby',
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _confettiController,
                builder: (context, _) {
                  if (_confettiController.isCompleted) {
                    return const SizedBox.shrink();
                  }
                  return CustomPaint(
                    painter: _ConfettiPainter(
                      progress: _confettiController.value,
                      particles: _particles,
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  },
);
  }

  String _joinNames(List<Player> group) {
    if (group.isEmpty) return '-';
    return group.map((p) => p.name).join(', ');
  }
}

class _EliminatedPlayerCard extends StatelessWidget {
  final Player player;

  const _EliminatedPlayerCard({required this.player});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final borderColor = switch (player.role) {
      RoleType.civilian => AppColors.primary,
      RoleType.undercover => AppColors.error,
      RoleType.mrWhite => AppColors.tertiary,
    };

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.mdRadius,
        side: BorderSide(color: borderColor, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.gutterLg),
        child: Row(
          children: [
            PlayerAvatar(
              name: player.name,
              emoji: player.avatarEmoji,
              backgroundColor: player.avatarColorValue != null
                  ? Color(player.avatarColorValue!)
                  : borderColor,
              foregroundColor: Colors.white,
            ),
            const SizedBox(width: AppSpacing.gutterMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tereliminasi',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    player.name,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            RoleBadge(role: player.role),
          ],
        ),
      ),
    );
  }
}

class _RoleSummaryTile extends StatelessWidget {
  final String roleLabel;
  final String wordLabel;
  final String playersLabel;
  final Color accentColor;

  const _RoleSummaryTile({
    required this.roleLabel,
    required this.wordLabel,
    required this.playersLabel,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                roleLabel,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: accentColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                wordLabel,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.gutterMd),
        Flexible(
          child: Text(
            playersLabel,
            textAlign: TextAlign.end,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

class _ConfettiParticle {
  final double xFraction;
  final double startDelay;
  final double speed;
  final double size;
  final double swayAmplitude;
  final double swayFrequency;
  final double rotationSpeed;
  final Color color;
  final bool isCircle;

  const _ConfettiParticle({
    required this.xFraction,
    required this.startDelay,
    required this.speed,
    required this.size,
    required this.swayAmplitude,
    required this.swayFrequency,
    required this.rotationSpeed,
    required this.color,
    required this.isCircle,
  });
}

class _ConfettiPainter extends CustomPainter {
  final double progress;
  final List<_ConfettiParticle> particles;

  const _ConfettiPainter({required this.progress, required this.particles});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;

    for (final p in particles) {
      final t = ((progress - p.startDelay) / (1 - p.startDelay)).clamp(
        0.0,
        1.0,
      );
      if (t <= 0) continue;

      final opacity = t > 0.75 ? ((1.0 - t) / 0.25).clamp(0.0, 1.0) : 1.0;
      paint.color = p.color.withValues(alpha: opacity * 0.9);

      final dx =
          p.xFraction * size.width +
          sin(t * pi * 2 * p.swayFrequency) * p.swayAmplitude;
      final dy = -20 + t * p.speed * (size.height + 60);

      canvas.save();
      canvas.translate(dx, dy);
      canvas.rotate(t * p.rotationSpeed * pi);

      if (p.isCircle) {
        canvas.drawCircle(Offset.zero, p.size * 0.45, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: p.size,
              height: p.size * 0.55,
            ),
            const Radius.circular(1.5),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
