import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/role_type.dart';
import '../bloc/game_cubit.dart';
import '../bloc/game_state.dart';
import '../widgets/game_page_header.dart';
import '../widgets/player_avatar.dart';
import '../widgets/role_badge.dart';
import '../widgets/sticky_action_bar.dart';

class MrWhiteGuessPage extends StatefulWidget {
  const MrWhiteGuessPage({super.key});

  @override
  State<MrWhiteGuessPage> createState() => _MrWhiteGuessPageState();
}

class _MrWhiteGuessPageState extends State<MrWhiteGuessPage> {
  final TextEditingController _guessController = TextEditingController();

  @override
  void dispose() {
    _guessController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocBuilder<GameCubit, GameState>(
      builder: (context, state) {
        final cubit = context.read<GameCubit>();
        final eliminatedPlayer = state.lastEliminatedPlayer;
        final playerName = eliminatedPlayer?.name ?? 'Mr. White';
        final canGuess =
            !state.isOnline ||
            (state.localPlayerId != null &&
                state.localPlayerId == state.pendingMrWhitePlayerId);

        return Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                GamePageHeader(
                  eyebrow: 'Kesempatan Terakhir',
                  eyebrowColor: AppColors.tertiary,
                  title: 'Tebakan Mr. White',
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
                      Card(
                        shape: RoundedRectangleBorder(
                          borderRadius: AppRadii.mdRadius,
                          side: const BorderSide(
                            color: AppColors.tertiary,
                            width: 1.5,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.gutterLg),
                          child: Row(
                            children: [
                              PlayerAvatar(
                                name: playerName,
                                emoji: eliminatedPlayer?.avatarEmoji,
                                backgroundColor:
                                    eliminatedPlayer?.avatarColorValue != null
                                    ? Color(eliminatedPlayer!.avatarColorValue!)
                                    : AppColors.tertiary,
                                foregroundColor: AppColors.onTertiary,
                              ),
                              const SizedBox(width: AppSpacing.gutterMd),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Tereliminasi',
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            color: AppColors.onSurfaceVariant,
                                          ),
                                    ),
                                    Text(
                                      playerName,
                                      style: theme.textTheme.headlineMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              const RoleBadge(role: RoleType.mrWhite),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.gutterLg),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.gutterLg),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Tebak Kata Rahasia Civilian',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                canGuess
                                    ? 'Jika tebakanmu benar, kamu langsung memenangkan permainan. Paket kata ronde ini adalah ${state.selectedCategory}.'
                                    : 'Menunggu $playerName menebak kata rahasia Civilian...',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: AppColors.onSurfaceVariant,
                                ),
                              ),
                              if (canGuess) ...[
                              const SizedBox(height: AppSpacing.gutterLg),
                              Text(
                                'Jawabanmu',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.gutterSm),
                              TextField(
                                controller: _guessController,
                                textInputAction: TextInputAction.done,
                                enabled: !state.isLoading,
                                onSubmitted: (value) {
                                  if (value.trim().isNotEmpty) {
                                    cubit.submitMrWhiteGuess(value);
                                  }
                                },
                                decoration: const InputDecoration(
                                  hintText: 'Ketik tebakan kata di sini',
                                ),
                              ),
                              const SizedBox(height: AppSpacing.gutterMd),
                              FilledButton(
                                onPressed: state.isLoading
                                    ? null
                                    : () => cubit.submitMrWhiteGuess(
                                        _guessController.text,
                                      ),
                                child: state.isLoading
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: AppColors.onPrimary,
                                        ),
                                      )
                                    : const Text('Kunci Tebakan'),
                              ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                StickyActionBar(
                  primaryButton: OutlinedButton(
                    onPressed: (state.isLoading || !canGuess)
                        ? null
                        : () => cubit.submitMrWhiteGuess(''),
                    child: Text(
                      canGuess
                          ? 'Lewati Tebakan'
                          : 'Menunggu Tebakan Mr. White...',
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
