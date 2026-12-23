import 'dart:async';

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
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  int? _remainingSeconds(GameState state) {
    final endsAt = state.phaseEndsAtEpochMs;
    if (endsAt == null) return null;
    if (!state.isOnline && !state.useTimer) return null;
    final diffMs = endsAt - DateTime.now().millisecondsSinceEpoch;
    return (diffMs / 1000).ceil().clamp(0, 999);
  }

  Future<void> _confirmBack(BuildContext context, GameCubit cubit) async {
    if (!cubit.state.isOnline) {
      cubit.returnToLobby();
      return;
    }
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari Room?'),
        content: const Text(
          'Permainan masih berlangsung. Jika keluar sekarang, kamu akan dihapus dari room ini.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.onError,
            ),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (leave == true && mounted) {
      cubit.returnToLobby();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocBuilder<GameCubit, GameState>(
      builder: (context, state) {
        final cubit = context.read<GameCubit>();
        final alivePlayers = state.alivePlayers;
        final isOnline = state.isOnline;
        final localSubmitted = state.hasLocalPlayerSubmittedVote;
        final localAlive = !isOnline || (state.localPlayer?.isAlive ?? true);
        final remaining = _remainingSeconds(state);
        assert(() {
          return true;
        }());

        Player? selectedPlayer;
        for (final player in alivePlayers) {
          if (player.id == _selectedTargetId) {
            selectedPlayer = player;
            break;
          }
        }

        final canSubmitVote =
            selectedPlayer != null &&
            (!isOnline || selectedPlayer.id != state.localPlayerId) &&
            !state.isLoading &&
            !localSubmitted &&
            localAlive;

        return Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                GamePageHeader(
                  onBack: () => _confirmBack(context, cubit),
                  eyebrow: 'Ronde ${state.roundNumber}',
                  eyebrowColor: AppColors.error,
                  title: 'Voting Eliminasi',
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (remaining != null) ...[
                        Text(
                          '${remaining}d',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: remaining <= 10
                                ? AppColors.error
                                : AppColors.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.gutterSm),
                      ],
                      Text(
                        isOnline
                            ? '${state.submittedVoterIds.length}/${alivePlayers.length} Vote'
                            : '${alivePlayers.length} Aktif',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: AppColors.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(AppSpacing.gutterLg),
                    children: [
                      Text(
                        isOnline
                            ? (localSubmitted
                                  ? 'Suaramu sudah terkirim. Menunggu pemain lain selesai voting...'
                                  : (!localAlive
                                        ? 'Kamu sudah tereliminasi. Menunggu hasil voting...'
                                        : 'Pilih satu pemain secara rahasia untuk dieliminasi.'))
                            : 'Berdasarkan hasil diskusi kelompok, pilih satu pemain dengan suara terbanyak untuk dieliminasi.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.gutterLg),
                      ...alivePlayers.map((player) {
                        final isSelected = player.id == _selectedTargetId;
                        final isSelf =
                            isOnline && player.id == state.localPlayerId;
                        final canSelect =
                            !state.isLoading &&
                            !localSubmitted &&
                            localAlive &&
                            !isSelf;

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
                              onTap: !canSelect
                                  ? null
                                  : () {
                                      SfxService.instance.play(
                                        SfxCue.subtleTick,
                                      );
                                      setState(
                                        () => _selectedTargetId = player.id,
                                      );
                                    },
                              child: Opacity(
                                opacity: isSelf ? 0.55 : 1.0,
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
                                      const SizedBox(
                                        width: AppSpacing.gutterMd,
                                      ),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              isSelf
                                                  ? '${player.name} (Kamu)'
                                                  : player.name,
                                              style: theme.textTheme.titleMedium
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                            ),
                                            Text(
                                              isSelf
                                                  ? 'Tidak bisa memilih diri sendiri'
                                                  : isSelected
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
                                        isSelf
                                            ? Icons.block_rounded
                                            : isSelected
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
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                StickyActionBar(
                  primaryButton: FilledButton(
                    onPressed: !canSubmitVote
                        ? null
                        : () {
                            final targetName = selectedPlayer!.name;
                            SfxService.instance.play(SfxCue.subtleTick);
                            cubit.eliminatePlayerDirectly(selectedPlayer.id);
                            if (isOnline) {
                              ScaffoldMessenger.of(context)
                                ..hideCurrentSnackBar()
                                ..showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Vote untuk $targetName terkirim.',
                                    ),
                                  ),
                                );
                            }
                          },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.error,
                      foregroundColor: AppColors.onError,
                    ),
                    child: Text(
                      localSubmitted
                          ? 'Menunggu Pemain Lain...'
                          : !localAlive
                          ? 'Kamu Sudah Tereliminasi'
                          : selectedPlayer == null
                          ? 'Pilih Pemain untuk Dieliminasi'
                          : (isOnline
                                ? 'Kirim Vote: ${selectedPlayer.name}'
                                : 'Eliminasi ${selectedPlayer.name}'),
                    ),
                  ),
                  secondaryButton: isOnline
                      ? null
                      : OutlinedButton(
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
