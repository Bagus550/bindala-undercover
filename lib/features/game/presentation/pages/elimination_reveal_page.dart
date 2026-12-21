import 'package:bindala_undercover/core/services/sfx_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/role_type.dart';
import '../bloc/game_cubit.dart';
import '../bloc/game_state.dart';
import '../widgets/player_avatar.dart';
import '../widgets/role_badge.dart';
import '../widgets/sticky_action_bar.dart';

class EliminationRevealPage extends StatefulWidget {
  const EliminationRevealPage({super.key});

  @override
  State<EliminationRevealPage> createState() => _EliminationRevealPageState();
}

class _EliminationRevealPageState extends State<EliminationRevealPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<double> _scale;
  late final Animation<Offset> _slide;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _scale = Tween<double>(
      begin: 0.78,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.14),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    _controller.forward();
  }

  void _finishReveal() {
    if (!mounted || _completed) return;
    _completed = true;
    SfxService.instance.play(SfxCue.subtleTick);
    context.read<GameCubit>().completeEliminationReveal();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocBuilder<GameCubit, GameState>(
      builder: (context, state) {
        final player = state.lastEliminatedPlayer;
        if (player == null) {
          return const Scaffold(
            body: Center(child: Text('Data eliminasi tidak tersedia.')),
          );
        }

        final (accentColor, headline, subtitle) = switch (player.role) {
          RoleType.undercover => (
            AppColors.error,
            '${player.name} adalah Undercover.',
            'Satu penyusup berhasil dijatuhkan dari permainan.',
          ),
          RoleType.mrWhite => (
            AppColors.tertiary,
            '${player.name} adalah Mr. White.',
            'Kesempatan terakhir menebak kata rahasia Civilian.',
          ),
          RoleType.civilian => (
            AppColors.primary,
            '${player.name} adalah Civilian.',
            'Warga tak bersalah ikut tereliminasi.',
          ),
        };

        return Scaffold(
          backgroundColor: AppColors.surface,
          body: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.gutterXl),
                      child: FadeTransition(
                        opacity: _fade,
                        child: SlideTransition(
                          position: _slide,
                          child: ScaleTransition(
                            scale: _scale,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'HASIL VOTING RONDE ${state.roundNumber}',
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: AppColors.onSurfaceVariant,
                                    letterSpacing: 1.1,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.gutterXl),
                                PlayerAvatar(
                                  name: player.name,
                                  emoji: player.avatarEmoji,
                                  backgroundColor:
                                      player.avatarColorValue != null
                                      ? Color(player.avatarColorValue!)
                                      : accentColor,
                                  foregroundColor: Colors.white,
                                  size: 92,
                                ),
                                const SizedBox(height: AppSpacing.gutterLg),
                                RoleBadge(role: player.role),
                                const SizedBox(height: AppSpacing.gutterLg),
                                Text(
                                  headline,
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.headlineMedium
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: AppSpacing.gutterSm),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.gutterLg,
                                    vertical: AppSpacing.gutterMd,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceContainerLowest,
                                    borderRadius: AppRadii.baseRadius,
                                    border: Border.all(
                                      color: AppColors.outlineVariant,
                                    ),
                                  ),
                                  child: Text(
                                    subtitle,
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                StickyActionBar(
                  primaryButton: FilledButton(
                    onPressed: state.isOnline ? null : _finishReveal,
                    child: Text(
                      state.isOnline ? 'Melanjutkan otomatis...' : 'Lanjutkan',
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
