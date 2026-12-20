import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../data/datasources/recent_players_storage.dart';
import '../bloc/game_cubit.dart';
import '../bloc/game_state.dart';
import '../widgets/sticky_action_bar.dart';
import 'how_to_play_page.dart';

class LobbyPage extends StatefulWidget {
  const LobbyPage({super.key});

  @override
  State<LobbyPage> createState() => _LobbyPageState();
}

class _LobbyPageState extends State<LobbyPage> {
  final RecentPlayersStorage _recentStorage = RecentPlayersStorage();
  final TextEditingController _nameController = TextEditingController();

  final List<String> _players = [];
  List<String> _recentPlayers = [];

  @override
  void initState() {
    super.initState();
    _loadRecentPlayers();
  }

  Future<void> _loadRecentPlayers() async {
    final cached = await _recentStorage.load();
    if (!mounted) return;
    setState(() {
      _recentPlayers = cached;
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _addPlayer() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    final exists = _players.any(
      (p) => p.trim().toLowerCase() == name.toLowerCase(),
    );

    final updatedRecent = await _recentStorage.recordPlayers([name]);
    if (!mounted) return;

    setState(() {
      if (!exists) {
        _players.add(name);
      }
      _recentPlayers = updatedRecent;
      _nameController.clear();
    });
  }

  void _addFromRecent(String name) {
    final exists = _players.any(
      (p) => p.trim().toLowerCase() == name.toLowerCase(),
    );
    if (exists) return;

    setState(() {
      _players.add(name);
    });
  }

  Future<void> _removeRecent(String name) async {
    final updated = await _recentStorage.removePlayer(name);
    if (!mounted) return;
    setState(() {
      _recentPlayers = updated;
    });
  }

  void _removePlayer(int index) {
    setState(() {
      _players.removeAt(index);
    });
  }

  Future<void> _startGame(GameCubit cubit) async {
    if (_players.isEmpty) return;
    final updatedRecent = await _recentStorage.recordPlayers(_players);
    if (!mounted) return;
    setState(() {
      _recentPlayers = updatedRecent;
    });
    await cubit.startGame(_players);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocBuilder<GameCubit, GameState>(
      builder: (context, state) {
        final cubit = context.read<GameCubit>();
        final totalPlayers = _players.length;
        final civilianCount =
            (totalPlayers - state.undercoverCount - state.mrWhiteCount).clamp(
              0,
              totalPlayers,
            );
        final canStart =
            totalPlayers >= 3 && civilianCount >= 1 && !state.isLoading;
        final categories = state.availableCategories.isNotEmpty
            ? state.availableCategories
            : [state.selectedCategory];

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
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const HowToPlayPage(),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: AppSpacing.gutterXl),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Daftar Pemain',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '$totalPlayers Pemain',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.gutterSm),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _nameController,
                              textInputAction: TextInputAction.done,
                              onSubmitted: (_) => _addPlayer(),
                              decoration: const InputDecoration(
                                hintText: 'Tambah nama pemain',
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.gutterSm),
                          OutlinedButton(
                            onPressed: _addPlayer,
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(96, 48),
                            ),
                            child: const Text('Tambah'),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.gutterMd),
                      if (_players.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(AppSpacing.gutterMd),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainerLowest,
                            borderRadius: AppRadii.baseRadius,
                            border: Border.all(color: AppColors.outlineVariant),
                          ),
                          child: Text(
                            'Belum ada pemain di ronde ini. Ketik nama atau pilih dari Recent di bawah.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        )
                      else
                        Wrap(
                          spacing: AppSpacing.gutterSm,
                          runSpacing: AppSpacing.gutterSm,
                          children: List.generate(_players.length, (index) {
                            final name = _players[index];
                            return Chip(
                              label: Text(name),
                              deleteIcon: const Icon(Icons.close, size: 16),
                              onDeleted: () => _removePlayer(index),
                              backgroundColor: AppColors.surfaceContainerLowest,
                              side: const BorderSide(
                                color: AppColors.outlineVariant,
                              ),
                              shape: const RoundedRectangleBorder(
                                borderRadius: AppRadii.baseRadius,
                              ),
                            );
                          }),
                        ),
                      if (_recentPlayers.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.gutterLg),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Recent',
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: AppColors.onSurfaceVariant,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            TextButton(
                              onPressed: () async {
                                await _recentStorage.clear();
                                if (!mounted) return;
                                setState(() => _recentPlayers = []);
                              },
                              child: const Text('Hapus Riwayat'),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.gutterSm),
                        Wrap(
                          spacing: AppSpacing.gutterSm,
                          runSpacing: AppSpacing.gutterSm,
                          children: _recentPlayers.map((name) {
                            final alreadyAdded = _players.any(
                              (p) =>
                                  p.trim().toLowerCase() == name.toLowerCase(),
                            );
                            return InputChip(
                              label: Text(name),
                              selected: alreadyAdded,
                              onPressed: alreadyAdded
                                  ? null
                                  : () => _addFromRecent(name),
                              deleteIcon: const Icon(Icons.close, size: 15),
                              onDeleted: () => _removeRecent(name),
                              backgroundColor: AppColors.surfaceContainerLowest,
                              selectedColor: AppColors.primaryContainer,
                              side: const BorderSide(
                                color: AppColors.outlineVariant,
                              ),
                              shape: const RoundedRectangleBorder(
                                borderRadius: AppRadii.baseRadius,
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.gutterXl),
                      Text(
                        'Komposisi Role',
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
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Civilian',
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                              color: AppColors.primary,
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                      Text(
                                        'Mayoritas, kata utama sama',
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                              color: AppColors.onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    '$civilianCount',
                                    style: theme.textTheme.headlineMedium
                                        ?.copyWith(
                                          color: AppColors.primary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                ],
                              ),
                              const Divider(height: AppSpacing.gutterXl),
                              _RoleStepperRow(
                                title: 'Undercover',
                                subtitle: 'Kata mirip, menyamar',
                                titleColor: AppColors.error,
                                value: state.undercoverCount,
                                onDecrement: state.undercoverCount > 1
                                    ? () => cubit.setUndercoverCount(
                                        state.undercoverCount - 1,
                                      )
                                    : null,
                                onIncrement:
                                    (state.undercoverCount +
                                            state.mrWhiteCount) <
                                        totalPlayers - 1
                                    ? () => cubit.setUndercoverCount(
                                        state.undercoverCount + 1,
                                      )
                                    : null,
                              ),
                              const SizedBox(height: AppSpacing.gutterLg),
                              _RoleStepperRow(
                                title: 'Mr. White',
                                subtitle: 'Tanpa kata, menebak kata',
                                titleColor: AppColors.tertiary,
                                value: state.mrWhiteCount,
                                onDecrement: state.mrWhiteCount > 0
                                    ? () => cubit.setMrWhiteCount(
                                        state.mrWhiteCount - 1,
                                      )
                                    : null,
                                onIncrement:
                                    (state.undercoverCount +
                                            state.mrWhiteCount) <
                                        totalPlayers - 1
                                    ? () => cubit.setMrWhiteCount(
                                        state.mrWhiteCount + 1,
                                      )
                                    : null,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.gutterXl),
                      Card(
                        child: SwitchListTile(
                          value: state.useTimer,
                          onChanged: cubit.setUseTimer,
                          activeThumbColor: AppColors.primary,
                          title: Text(
                            'Timer Diskusi',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(
                            state.useTimer
                                ? 'Aktif (02:00 per ronde)'
                                : 'Nonaktif (diskusi bebas tanpa batas waktu)',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.gutterXl),
                      Text(
                        'Paket Kata Rahasia',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.gutterSm),
                      Wrap(
                        spacing: AppSpacing.gutterSm,
                        runSpacing: AppSpacing.gutterSm,
                        children: categories.map((category) {
                          final selected = state.selectedCategory == category;
                          return ChoiceChip(
                            label: Text(category),
                            selected: selected,
                            selectedColor: AppColors.primary,
                            backgroundColor: AppColors.surfaceContainerLowest,
                            labelStyle: TextStyle(
                              color: selected
                                  ? AppColors.onPrimary
                                  : AppColors.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                            side: BorderSide(
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.outlineVariant,
                            ),
                            onSelected: (_) => cubit.selectCategory(category),
                          );
                        }).toList(),
                      ),
                      if (totalPlayers < 3 || civilianCount < 1) ...[
                        const SizedBox(height: AppSpacing.gutterMd),
                        Text(
                          totalPlayers < 3
                              ? 'Minimal 3 pemain untuk memulai ronde.'
                              : 'Komposisi role harus menyisakan minimal 1 Civilian.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppColors.error,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                StickyActionBar(
                  primaryButton: FilledButton.icon(
                    onPressed: canStart ? () => _startGame(cubit) : null,
                    icon: state.isLoading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.onPrimary,
                            ),
                          )
                        : const Icon(Icons.style_outlined),
                    label: const Text('Bagikan Kata Rahasia'),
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

class _HeaderSection extends StatelessWidget {
  final VoidCallback onHelpTap;

  const _HeaderSection({required this.onHelpTap});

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
              Row(
                children: [
                  Text(
                    'Undercover',
                    style: theme.textTheme.headlineLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.gutterSm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Pass & Play',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.onPrimaryContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Siapkan pemain dan komposisi role',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        OutlinedButton(
          onPressed: onHelpTap,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(44, 44),
            padding: EdgeInsets.zero,
          ),
          child: const Icon(Icons.help_outline),
        ),
      ],
    );
  }
}

class _RoleStepperRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color titleColor;
  final int value;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;

  const _RoleStepperRow({
    required this.title,
    required this.subtitle,
    required this.titleColor,
    required this.value,
    required this.onDecrement,
    required this.onIncrement,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: titleColor,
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
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.outlineVariant),
            borderRadius: AppRadii.baseRadius,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed: onDecrement,
                icon: const Icon(Icons.remove, size: 18),
                constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
                padding: EdgeInsets.zero,
              ),
              SizedBox(
                width: 28,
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
                constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
                padding: EdgeInsets.zero,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
