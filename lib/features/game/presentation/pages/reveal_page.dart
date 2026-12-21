import 'package:bindala_undercover/core/services/sfx_service.dart';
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
import '../widgets/sticky_action_bar.dart';

class RevealPage extends StatelessWidget {
  const RevealPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocBuilder<GameCubit, GameState>(
      builder: (context, state) {
        final cubit = context.read<GameCubit>();
        final player = state.currentRevealPlayer;
        final total = state.players.length;

        if (player == null || total == 0) {
          return const Scaffold(
            body: Center(child: Text('Data pemain tidak tersedia.')),
          );
        }

        final isOnline = state.isOnline;
        final waitingForOthers = isOnline && cubit.hasLocalRevealAckSent;
        final isLastPlayer = !isOnline && state.revealIndex >= total - 1;

        final accentColor = switch (player.role) {
          RoleType.civilian => AppColors.primary,
          RoleType.undercover => AppColors.error,
          RoleType.mrWhite => AppColors.tertiary,
        };
        final badgeBg = accentColor.withValues(alpha: 0.14);

        final wordDisplay = switch (player.role) {
          RoleType.mrWhite => 'Tanpa Kata',
          _ => player.secretWord ?? '-',
        };

        final helperText = switch (player.role) {
          RoleType.civilian => 'Hafalkan kata ini. Berikan petunjuk yang tepat tanpa terlalu gamblang agar penyusup tidak menebaknya.',
          RoleType.undercover => 'Kata ini berbeda tipis dari Civilian. Menyamarlah dan ikuti alur diskusi tanpa membocorkan posisi.',
          RoleType.mrWhite => 'Kamu tidak mendapat kata. Dengarkan petunjuk pemain lain dan siapkan tebakan jika tereliminasi.',
        };

        return Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                GamePageHeader(
                  onBack: cubit.returnToLobby,
                  eyebrow: 'Pembagian Kata',
                  title: isOnline
                      ? 'Kartu Rahasia Kamu'
                      : 'Pemain ${state.revealIndex + 1} dari $total',
                  trailing: const SizedBox(width: 44),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.gutterLg),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        PlayerAvatar(
                          name: player.name,
                          emoji: player.avatarEmoji,
                          backgroundColor: player.avatarColorValue != null
                              ? Color(player.avatarColorValue!)
                              : AppColors.primaryContainer,
                          foregroundColor: AppColors.onPrimaryContainer,
                          size: 64,
                        ),
                        const SizedBox(height: AppSpacing.gutterMd),
                        Text(
                          player.name,
                          style: theme.textTheme.headlineLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Pastikan layar tidak terlihat oleh pemain lain sebelum membuka kartu rahasiamu.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.gutterXl),
                        SizedBox(
                          width: double.infinity,
                          child: Card(
                            shape: RoundedRectangleBorder(
                              borderRadius: AppRadii.mdRadius,
                              side: BorderSide(
                                color: state.isCurrentRoleRevealed
                                    ? accentColor
                                    : AppColors.outlineVariant,
                                width: 1.5,
                              ),
                            ),
                            child: InkWell(
                              borderRadius: AppRadii.mdRadius,
                              onTap: () {
                                SfxService.instance.play(SfxCue.cardFlip);
                                cubit.setCurrentRoleRevealed(
                                  !state.isCurrentRoleRevealed,
                                );
                              },

                              child: Padding(
                                padding: const EdgeInsets.all(
                                  AppSpacing.gutterXl,
                                ),
                                child: state.isCurrentRoleRevealed
                                    ? Column(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 6,
                                            ),
                                            decoration: BoxDecoration(
                                              color: badgeBg,
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              border: Border.all(
                                                color: accentColor.withValues(
                                                  alpha: 0.35,
                                                ),
                                              ),
                                            ),
                                            child: Text(
                                              'Kata Rahasia Kamu',
                                              style: theme.textTheme.labelLarge
                                                  ?.copyWith(
                                                    color: accentColor,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                            ),
                                          ),

                                          const Divider(
                                            height: AppSpacing.gutterXl,
                                          ),
                                          Text(
                                            wordDisplay,
                                            textAlign: TextAlign.center,
                                            style: theme.textTheme.headlineLarge
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w800,
                                                ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            'Paket: ${state.selectedCategory}',
                                            style: theme.textTheme.bodyMedium
                                                ?.copyWith(
                                                  color: AppColors
                                                      .onSurfaceVariant,
                                                ),
                                          ),
                                          const Divider(
                                            height: AppSpacing.gutterXl,
                                          ),
                                          Text(
                                            helperText,
                                            textAlign: TextAlign.center,
                                            style: theme.textTheme.bodyMedium
                                                ?.copyWith(
                                                  color: AppColors
                                                      .onSurfaceVariant,
                                                ),
                                          ),
                                        ],
                                      )
                                    : Column(
                                        children: [
                                          const Icon(
                                            Icons.visibility_outlined,
                                            size: 36,
                                            color: AppColors.primary,
                                          ),
                                          const SizedBox(
                                            height: AppSpacing.gutterMd,
                                          ),
                                          Text(
                                            'Ketuk untuk Membuka Kartu',
                                            style: theme.textTheme.titleMedium
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'Tutup kembali sebelum menyerahkan HP',
                                            style: theme.textTheme.bodyMedium
                                                ?.copyWith(
                                                  color: AppColors
                                                      .onSurfaceVariant,
                                                ),
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                StickyActionBar(
                  primaryButton: FilledButton(
                    onPressed: (state.isCurrentRoleRevealed && !waitingForOthers)
                        ? cubit.nextRevealPlayer
                        : null,
                    child: Text(
                      waitingForOthers
                          ? 'Menunggu Pemain Lain...'
                          : isOnline
                          ? 'Sudah Ingat & Siap Diskusi'
                          : isLastPlayer
                          ? 'Selesai & Mulai Diskusi'
                          : 'Sudah Ingat, Tutup & Lanjut',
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
