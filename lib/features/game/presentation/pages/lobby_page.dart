import 'package:bindala_undercover/core/services/app_update_service.dart';
import 'package:bindala_undercover/core/services/sfx_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/round_phase.dart';
import '../bloc/game_cubit.dart';
import '../bloc/game_state.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/online_room_sheet.dart';
import '../widgets/sticky_action_bar.dart';
import 'how_to_play_page.dart';

class LobbyPage extends StatefulWidget {
  const LobbyPage({super.key});

  @override
  State<LobbyPage> createState() => _LobbyPageState();
}

class _LobbyPageState extends State<LobbyPage> {
  static bool _checkedPendingReconnect = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      AppUpdateConfig.checkAuto(context);
      _promptReconnectIfAvailable();
    });
  }

  String _phaseLabel(RoundPhase phase) => switch (phase) {
    RoundPhase.lobby => 'Lobby Menunggu',
    RoundPhase.playerSetup => 'Persiapan Pemain',
    RoundPhase.reveal => 'Pembagian Kata',
    RoundPhase.discussion => 'Sesi Diskusi',
    RoundPhase.voting => 'Voting Eliminasi',
    RoundPhase.eliminationReveal => 'Pengungkapan Eliminasi',
    RoundPhase.mrWhiteGuess => 'Tebakan Mr. White',
    RoundPhase.gameOver => 'Laporan Akhir Ronde',
  };

  Future<void> _promptReconnectIfAvailable() async {
    if (_checkedPendingReconnect) return;
    _checkedPendingReconnect = true;
    final cubit = context.read<GameCubit>();
    if (cubit.state.isOnline) return;

    final pending = await cubit.checkSavedOnlineSession();
    if (!mounted || pending == null || cubit.state.isOnline) return;

    final shouldRejoin = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        title: const Text('Gabung Kembali ke Room?'),
        content: Text(
          'Kamu masih punya sesi aktif di room ${pending.credential.roomCode} '
          'sebagai "${pending.playerName}".\n\n'
          'Kondisi saat ini: ${_phaseLabel(pending.phase)} '
          '(Putaran ${pending.roundNumber}).',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Hapus Sesi'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Gabung Kembali'),
          ),
        ],
      ),
    );

    if (!mounted) return;
    if (shouldRejoin == true) {
      await cubit.reconnectOnlineRoom(
        pending.credential,
        serverUrl: pending.serverUrl,
      );
    } else if (shouldRejoin == false) {
      await cubit.dismissSavedOnlineSession(pending.credential.roomCode);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocBuilder<GameCubit, GameState>(
      builder: (context, state) {
        final cubit = context.read<GameCubit>();
        final totalPlayers = state.playerCount;
        final civilianCount =
            (totalPlayers - state.undercoverCount - state.mrWhiteCount).clamp(
              0,
              totalPlayers,
            );
        final canProceed =
            totalPlayers >= 3 && civilianCount >= 1 && !state.isLoading;
        final categories = state.availableCategories.isNotEmpty
            ? state.availableCategories
            : [state.selectedCategory];

        final canStartOnline =
            state.isHost &&
            state.players.where((p) => state.isPlayerConnected(p.id)).length ==
                state.playerCount &&
            state.playerCount >= 3 &&
            !state.isLoading;

        return Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(AppSpacing.gutterLg),
                    children: [
                      _HeaderSection(
                        onHelpTap: () {
                          SfxService.instance.play(SfxCue.subtleTick);
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const HowToPlayPage(),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: AppSpacing.gutterXl),
                      if (state.isOnline)
                        OnlineLobbyWaitingCard(
                          state: state,
                          onStartGame: () {
                            SfxService.instance.play(SfxCue.subtleTick);
                            cubit.startOnlineGame();
                          },
                          onLeaveRoom: () async {
                            SfxService.instance.play(SfxCue.subtleTick);
                            final confirmed = await showLeaveRoomConfirmDialog(
                              context,
                              isInGame: false,
                            );
                            if (confirmed && mounted) {
                              cubit.leaveOnlineRoom();
                            }
                          },
                        )
                      else ...[
                      _TableSetupCard(
                        totalPlayers: totalPlayers,
                        civilianCount: civilianCount,
                        undercoverCount: state.undercoverCount,
                        mrWhiteCount: state.mrWhiteCount,
                        onDecrementPlayers: totalPlayers > 3
                            ? () {
                                SfxService.instance.play(SfxCue.subtleTick);
                                cubit.setPlayerCount(totalPlayers - 1);
                              }
                            : null,
                        onIncrementPlayers: totalPlayers < 12
                            ? () {
                                SfxService.instance.play(SfxCue.subtleTick);
                                cubit.setPlayerCount(totalPlayers + 1);
                              }
                            : null,
                        onDecrementUndercover: state.undercoverCount > 1
                            ? () {
                                SfxService.instance.play(SfxCue.subtleTick);
                                cubit.setUndercoverCount(
                                  state.undercoverCount - 1,
                                );
                              }
                            : null,
                        onIncrementUndercover:
                            (state.undercoverCount + state.mrWhiteCount) <
                                totalPlayers - 1
                            ? () {
                                SfxService.instance.play(SfxCue.subtleTick);
                                cubit.setUndercoverCount(
                                  state.undercoverCount + 1,
                                );
                              }
                            : null,
                        onDecrementMrWhite: state.mrWhiteCount > 0
                            ? () {
                                SfxService.instance.play(SfxCue.subtleTick);
                                cubit.setMrWhiteCount(state.mrWhiteCount - 1);
                              }
                            : null,
                        onIncrementMrWhite:
                            (state.undercoverCount + state.mrWhiteCount) <
                                totalPlayers - 1
                            ? () {
                                SfxService.instance.play(SfxCue.subtleTick);
                                cubit.setMrWhiteCount(state.mrWhiteCount + 1);
                              }
                            : null,
                      ),
                      const SizedBox(height: AppSpacing.gutterMd),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.gutterLg,
                            vertical: AppSpacing.gutterMd,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(
                                    alpha: 0.1,
                                  ),
                                  borderRadius: AppRadii.baseRadius,
                                ),
                                child: const Icon(
                                  Icons.timer_outlined,
                                  color: AppColors.primary,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.gutterMd),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Timer Diskusi',
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    Text(
                                      state.useTimer
                                          ? 'Aktif (02:00 per ronde)'
                                          : 'Nonaktif (tanpa batas waktu)',
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            color: AppColors.onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              Switch(
                                value: state.useTimer,
                                onChanged: (value) {
                                  SfxService.instance.play(SfxCue.subtleTick);
                                  cubit.setUseTimer(value);
                                },
                                activeThumbColor: AppColors.primary,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.gutterMd),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.gutterLg),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withValues(
                                        alpha: 0.1,
                                      ),
                                      borderRadius: AppRadii.baseRadius,
                                    ),
                                    child: const Icon(
                                      Icons.emoji_events_outlined,
                                      color: AppColors.primary,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.gutterMd),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Jumlah Ronde',
                                          style: theme.textTheme.titleMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                        Text(
                                          'Skor diakumulasi ke leaderboard',
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                                color:
                                                    AppColors.onSurfaceVariant,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  _StepperControl(
                                    value: state.totalRounds,
                                    onDecrement: state.totalRounds > 1
                                        ? () {
                                            SfxService.instance.play(
                                              SfxCue.subtleTick,
                                            );
                                            cubit.setTotalRounds(
                                              state.totalRounds - 1,
                                            );
                                          }
                                        : null,
                                    onIncrement: state.totalRounds < 10
                                        ? () {
                                            SfxService.instance.play(
                                              SfxCue.subtleTick,
                                            );
                                            cubit.setTotalRounds(
                                              state.totalRounds + 1,
                                            );
                                          }
                                        : null,
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.gutterMd),
                              Row(
                                children: [1, 3, 5, 7].map((preset) {
                                  final selected = state.totalRounds == preset;
                                  return Expanded(
                                    child: Padding(
                                      padding: EdgeInsets.only(
                                        right: preset == 7
                                            ? 0
                                            : AppSpacing.gutterSm,
                                      ),
                                      child: Material(
                                        color: selected
                                            ? AppColors.primary
                                            : AppColors.surfaceContainerLow,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: AppRadii.baseRadius,
                                          side: BorderSide(
                                            color: selected
                                                ? AppColors.primary
                                                : AppColors.outlineVariant,
                                          ),
                                        ),
                                        child: InkWell(
                                          borderRadius: AppRadii.baseRadius,
                                          onTap: () {
                                            SfxService.instance.play(
                                              SfxCue.subtleTick,
                                            );
                                            cubit.setTotalRounds(preset);
                                          },
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 8,
                                            ),
                                            child: Text(
                                              '$preset Ronde',
                                              textAlign: TextAlign.center,
                                              style: theme.textTheme.labelMedium
                                                  ?.copyWith(
                                                    color: selected
                                                        ? AppColors.onPrimary
                                                        : AppColors.onSurface,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.gutterXl),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Paket Kata Rahasia',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Pilih 1 dek',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: AppColors.onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.gutterSm),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: categories.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisSpacing: AppSpacing.gutterSm,
                              crossAxisSpacing: AppSpacing.gutterSm,
                              childAspectRatio: 1.85,
                            ),
                        itemBuilder: (context, index) {
                          final category = categories[index];
                          final selected = state.selectedCategory == category;
                          return _DeckCard(
                            title: category,
                            icon: _iconForCategory(category),
                            selected: selected,
                            onTap: () {
                              SfxService.instance.play(SfxCue.subtleTick);
                              cubit.selectCategory(category);
                            },
                          );
                        },
                      ),
                      ],
                    ],
                  ),
                ),
                StickyActionBar(
                  primaryButton: state.isOnline
                      ? FilledButton.icon(
                          onPressed: canStartOnline
                              ? () {
                                  SfxService.instance.play(SfxCue.subtleTick);
                                  cubit.startOnlineGame();
                                }
                              : null,
                          icon: const Icon(Icons.play_arrow),
                          label: Text(
                            state.isHost
                                ? 'Mulai Permainan Online'
                                : 'Menunggu Host Memulai...',
                          ),
                        )
                      : FilledButton.icon(
                          onPressed: canProceed
                              ? () {
                                  SfxService.instance.play(SfxCue.subtleTick);
                                  cubit.goToPlayerSetup();
                                }
                              : null,
                          icon: const Icon(Icons.group_add_outlined),
                          label: Text('Lanjut Isi $totalPlayers Pemain'),
                        ),
                  secondaryButton: state.isOnline
                      ? null
                      : Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  SfxService.instance.play(SfxCue.subtleTick);
                                  showOnlineRoomSheet(context, isJoin: false);
                                },
                                icon: const Icon(Icons.wifi, size: 18),
                                label: const Text('Buat Room Online'),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.gutterSm),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  SfxService.instance.play(SfxCue.subtleTick);
                                  showOnlineRoomSheet(context, isJoin: true);
                                },
                                icon: const Icon(Icons.login, size: 18),
                                label: const Text('Gabung Room'),
                              ),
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

  IconData _iconForCategory(String category) {
    final lower = category.toLowerCase();
    if (lower.contains('makan') || lower.contains('minum')) {
      return Icons.restaurant_outlined;
    }
    if (lower.contains('hewan') || lower.contains('binatang')) {
      return Icons.pets_outlined;
    }
    if (lower.contains('profesi') || lower.contains('hobi')) {
      return Icons.work_outline;
    }
    if (lower.contains('benda') || lower.contains('barang')) {
      return Icons.chair_outlined;
    }
    if (lower.contains('tempat') || lower.contains('lokasi')) {
      return Icons.place_outlined;
    }
    return Icons.style_outlined;
  }
}

class _HeaderSection extends StatelessWidget {
  final VoidCallback onHelpTap;

  const _HeaderSection({required this.onHelpTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        ClipRRect(
          borderRadius: AppRadii.mdRadius,
          child: Image.asset(
            'assets/icons/icons.png',
            width: 44,
            height: 44,
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(width: AppSpacing.gutterMd),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'Undercover',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.gutterSm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: AppRadii.fullRadius,
                    ),
                    child: Text(
                      'Pass & Play',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                'Atur meja & peran sebelum giliran isi nama',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.gutterSm),
        OutlinedButton(
          onPressed: onHelpTap,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(42, 42),
            padding: EdgeInsets.zero,
            shape: const RoundedRectangleBorder(
              borderRadius: AppRadii.mdRadius,
            ),
          ),
          child: const Icon(Icons.help_outline, size: 20),
        ),
      ],
    );
  }
}

class _TableSetupCard extends StatelessWidget {
  final int totalPlayers;
  final int civilianCount;
  final int undercoverCount;
  final int mrWhiteCount;
  final VoidCallback? onDecrementPlayers;
  final VoidCallback? onIncrementPlayers;
  final VoidCallback? onDecrementUndercover;
  final VoidCallback? onIncrementUndercover;
  final VoidCallback? onDecrementMrWhite;
  final VoidCallback? onIncrementMrWhite;

  const _TableSetupCard({
    required this.totalPlayers,
    required this.civilianCount,
    required this.undercoverCount,
    required this.mrWhiteCount,
    required this.onDecrementPlayers,
    required this.onIncrementPlayers,
    required this.onDecrementUndercover,
    required this.onIncrementUndercover,
    required this.onDecrementMrWhite,
    required this.onIncrementMrWhite,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final segments = <(int count, Color color)>[
      if (civilianCount > 0) (civilianCount, AppColors.primary),
      if (undercoverCount > 0) (undercoverCount, AppColors.secondary),
      if (mrWhiteCount > 0) (mrWhiteCount, AppColors.tertiary),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.gutterLg),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: AppRadii.baseRadius,
                  ),
                  child: const Icon(
                    Icons.groups_outlined,
                    color: AppColors.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: AppSpacing.gutterMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Jumlah Pemain',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Minimal 3, maksimal 12 pemain',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                _StepperControl(
                  value: totalPlayers,
                  onDecrement: onDecrementPlayers,
                  onIncrement: onIncrementPlayers,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.gutterMd),
            ClipRRect(
              borderRadius: AppRadii.fullRadius,
              child: SizedBox(
                height: 8,
                child: Row(
                  children: [
                    for (var i = 0; i < segments.length; i++) ...[
                      if (i > 0) const SizedBox(width: 2),
                      Expanded(
                        flex: segments[i].$1,
                        child: Container(color: segments[i].$2),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const Divider(height: AppSpacing.gutterXl),
            _CompactRoleRow(
              dotColor: AppColors.primary,
              title: 'Civilian',
              subtitle: 'Mayoritas, kata utama sama',
              trailing: Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: AppRadii.baseRadius,
                ),
                child: Text(
                  '$civilianCount',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.gutterMd),
            _CompactRoleRow(
              dotColor: AppColors.secondary,
              title: 'Undercover',
              subtitle: 'Kata mirip, menyamar',
              titleColor: AppColors.secondary,
              trailing: _StepperControl(
                value: undercoverCount,
                onDecrement: onDecrementUndercover,
                onIncrement: onIncrementUndercover,
              ),
            ),
            const SizedBox(height: AppSpacing.gutterMd),
            _CompactRoleRow(
              dotColor: AppColors.tertiary,
              title: 'Mr. White',
              subtitle: 'Tanpa kata, menebak kata',
              titleColor: AppColors.tertiary,
              trailing: _StepperControl(
                value: mrWhiteCount,
                onDecrement: onDecrementMrWhite,
                onIncrement: onIncrementMrWhite,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompactRoleRow extends StatelessWidget {
  final Color dotColor;
  final String title;
  final String subtitle;
  final Color? titleColor;
  final Widget trailing;

  const _CompactRoleRow({
    required this.dotColor,
    required this.title,
    required this.subtitle,
    this.titleColor,
    required this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
        ),
        const SizedBox(width: AppSpacing.gutterMd),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: titleColor ?? AppColors.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                subtitle,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        trailing,
      ],
    );
  }
}

class _StepperControl extends StatelessWidget {
  final int value;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;

  const _StepperControl({
    required this.value,
    required this.onDecrement,
    required this.onIncrement,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        border: Border.all(color: AppColors.outlineVariant),
        borderRadius: AppRadii.baseRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: onDecrement,
            icon: const Icon(Icons.remove, size: 18),
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            padding: EdgeInsets.zero,
          ),
          SizedBox(
            width: 26,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          IconButton(
            onPressed: onIncrement,
            icon: const Icon(Icons.add, size: 18),
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            padding: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }
}

class _DeckCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _DeckCard({
    required this.title,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bgColor = selected
        ? AppColors.primary
        : AppColors.surfaceContainerLowest;
    final borderColor = selected ? AppColors.primary : AppColors.outlineVariant;
    final fgColor = selected ? AppColors.onPrimary : AppColors.onSurface;
    final subColor = selected
        ? AppColors.onPrimary.withValues(alpha: 0.85)
        : AppColors.onSurfaceVariant;

    return Material(
      color: bgColor,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.mdRadius,
        side: BorderSide(color: borderColor, width: 1.5),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.mdRadius,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.gutterMd),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(
                icon,
                size: 20,
                color: selected ? AppColors.onPrimary : AppColors.primary,
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: fgColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    selected ? 'Dek aktif' : 'Ketuk untuk pilih',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: subColor,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
