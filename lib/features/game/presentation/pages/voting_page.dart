import 'package:bindala_undercover/core/services/sfx_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/player.dart';
import '../bloc/game_cubit.dart';
import '../bloc/game_state.dart';
import '../widgets/game_page_header.dart';
import '../widgets/player_avatar.dart';
import '../widgets/sticky_action_bar.dart';

class VotingPage extends StatefulWidget {
  const VotingPage({super.key});

  @override
  State<VotingPage> createState() => _VotingPageState();
}

class _VotingPageState extends State<VotingPage> {
  String? _selectedTargetId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocBuilder<GameCubit, GameState>(
      builder: (context, state) {
        final cubit = context.read<GameCubit>();
        final alivePlayers = state.alivePlayers;

        Player? selectedPlayer;
        for (final player in alivePlayers) {
          if (player.id == _selectedTargetId) {
            selectedPlayer = player;
            break;
          }
        }

        return Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                GamePageHeader(
                  onBack: cubit.returnToLobby,
                  eyebrow: 'Ronde ${state.roundNumber}',
                  eyebrowColor: AppColors.error,
                  title: 'Voting Eliminasi',
                  trailing: Text(
                    '${alivePlayers.length} Aktif',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: AppColors.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(AppSpacing.gutterLg),
                    children: [
                      Text(
                        'Berdasarkan hasil diskusi kelompok, pilih satu pemain dengan suara terbanyak untuk dieliminasi.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.gutterLg),
                      ...alivePlayers.map((player) {
                        final isSelected = player.id == _selectedTargetId;

                        return Padding(
                          padding: const EdgeInsets.only(
                            bottom: AppSpacing.gutterSm,
                          ),
                          child: Card(
                            shape: RoundedRectangleBorder(
                              borderRadius: AppRadii.mdRadius,
                              side: BorderSide(
                                color: isSelected
                                    ? AppColors.error
                                    : AppColors.outlineVariant,
                                width: isSelected ? 1.5 : 1,
                              ),
                            ),
                            child: InkWell(
                              borderRadius: AppRadii.mdRadius,
                              onTap: state.isLoading
                                  ? null
                                  : () {
                                      SfxService.instance.play(
                                        SfxCue.subtleTick,
                                      );
                                      setState(
                                        () => _selectedTargetId = player.id,
                                      );
                                    },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.gutterLg,
                                  vertical: AppSpacing.gutterMd,
                                ),
                                child: Row(
                                  children: [
                                    PlayerAvatar(
                                      name: player.name,
                                      emoji: player.avatarEmoji,
                                      backgroundColor: isSelected
                                          ? AppColors.error
                                          : (player.avatarColorValue != null
                                                ? Color(
                                                    player.avatarColorValue!,
                                                  )
                                                : AppColors.primaryContainer),
                                      foregroundColor: isSelected
                                          ? AppColors.onError
                                          : AppColors.onPrimaryContainer,
                                      size: 44,
                                    ),
                                    const SizedBox(width: AppSpacing.gutterMd),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            player.name,
                                            style: theme.textTheme.titleMedium
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                          Text(
                                            isSelected
                                                ? 'Terpilih untuk eliminasi'
                                                : 'Ketuk untuk pilih',
                                            style: theme.textTheme.bodyMedium
                                                ?.copyWith(
                                                  color: isSelected
                                                      ? AppColors.error
                                                      : AppColors
                                                            .onSurfaceVariant,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Icon(
                                      isSelected
                                          ? Icons.check_circle
                                          : Icons.radio_button_unchecked,
                                      color: isSelected
                                          ? AppColors.error
                                          : AppColors.outline,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                StickyActionBar(
                  primaryButton: FilledButton(
                    onPressed: (selectedPlayer == null || state.isLoading)
                        ? null
                        : () => cubit.eliminatePlayerDirectly(
                            selectedPlayer!.id,
                          ),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.error,
                      foregroundColor: AppColors.onError,
                    ),
                    child: Text(
                      selectedPlayer == null
                          ? 'Pilih Pemain untuk Dieliminasi'
                          : 'Eliminasi ${selectedPlayer.name}',
                    ),
                  ),
                  secondaryButton: OutlinedButton(
                    onPressed: state.isLoading
                        ? null
                        : () {
                            SfxService.instance.play(SfxCue.subtleTick);
                            cubit.skipVotingTie();
                          },
                    child: const Text('Voting Seri (Lanjut Ronde)'),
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
