import 'package:bindala_undercover/core/services/app_update_service.dart';
import 'package:bindala_undercover/core/services/sfx_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../data/datasources/recent_players_storage.dart';
import '../bloc/game_cubit.dart';
import '../bloc/game_state.dart';
import '../widgets/player_avatar.dart';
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

  static const List<Color> _avatarColors = [
    AppColors.primary,
    AppColors.secondary,
    AppColors.tertiary,
    AppColors.primaryContainer,
    AppColors.secondaryContainer,
    AppColors.tertiaryContainer,
  ];

  @override
  void initState() {
    super.initState();
    _loadRecentPlayers();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      AppUpdateConfig.checkAuto(context);
    });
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
                          SfxService.instance.play(SfxCue.subtleTick);
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const HowToPlayPage(),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: AppSpacing.gutterLg),
                      _TableSummaryCard(
                        totalPlayers: totalPlayers,
                        civilianCount: civilianCount,
                        undercoverCount: state.undercoverCount,
                        mrWhiteCount: state.mrWhiteCount,
                      ),
                      const SizedBox(height: AppSpacing.gutterXl),
                      _SectionHeader(
                        title: 'Daftar Pemain',
                        trailing: 'Min. 3 pemain',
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
                          OutlinedButton.icon(
                            onPressed: () {
                              SfxService.instance.play(SfxCue.subtleTick);
                              _addPlayer();
                            },
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(108, 48),
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.gutterMd,
                              ),
                            ),
                            icon: const Icon(
                              Icons.person_add_alt_1_outlined,
                              size: 18,
                            ),
                            label: const Text('Tambah'),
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
                            borderRadius: AppRadii.mdRadius,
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
                            final avatarColor =
                                _avatarColors[index % _avatarColors.length];
                            return _PlayerPillChip(
                              name: name,
                              avatarColor: avatarColor,
                              onRemove: () => _removePlayer(index),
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
                                SfxService.instance.play(SfxCue.subtleTick);
                                await _recentStorage.clear();
                                if (!mounted) return;
                                setState(() => _recentPlayers = []);
                              },
                              child: const Text('Hapus Riwayat'),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.gutterXs),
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
                                borderRadius: AppRadii.fullRadius,
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.gutterXl),
                      const _SectionHeader(title: 'Komposisi Role'),
                      const SizedBox(height: AppSpacing.gutterSm),
                      _RoleCompositionCard(
                        icon: Icons.shield_outlined,
                        accentColor: AppColors.primary,
                        title: 'Civilian',
                        subtitle: 'Mayoritas, kata utama sama',
                        trailing: Container(
                          width: 40,
                          height: 40,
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
                      const SizedBox(height: AppSpacing.gutterSm),
                      _RoleCompositionCard(
                        icon: Icons.theater_comedy_outlined,
                        accentColor: AppColors.secondary,
                        title: 'Undercover',
                        subtitle: 'Kata mirip, menyamar',
                        trailing: _RoleStepper(
                          value: state.undercoverCount,
                          onDecrement: state.undercoverCount > 1
                              ? () {
                                  SfxService.instance.play(SfxCue.subtleTick);
                                  cubit.setUndercoverCount(
                                    state.undercoverCount - 1,
                                  );
                                }
                              : null,
                          onIncrement:
                              (state.undercoverCount + state.mrWhiteCount) <
                                  totalPlayers - 1
                              ? () {
                                  SfxService.instance.play(SfxCue.subtleTick);
                                  cubit.setUndercoverCount(
                                    state.undercoverCount + 1,
                                  );
                                }
                              : null,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.gutterSm),
                      _RoleCompositionCard(
                        icon: Icons.question_mark_rounded,
                        accentColor: AppColors.tertiary,
                        title: 'Mr. White',
                        subtitle: 'Tanpa kata, menebak kata',
                        trailing: _RoleStepper(
                          value: state.mrWhiteCount,
                          onDecrement: state.mrWhiteCount > 0
                              ? () {
                                  SfxService.instance.play(SfxCue.subtleTick);
                                  cubit.setMrWhiteCount(
                                    state.mrWhiteCount - 1,
                                  );
                                }
                              : null,
                          onIncrement:
                              (state.undercoverCount + state.mrWhiteCount) <
                                  totalPlayers - 1
                              ? () {
                                  SfxService.instance.play(SfxCue.subtleTick);
                                  cubit.setMrWhiteCount(
                                    state.mrWhiteCount + 1,
                                  );
                                }
                              : null,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.gutterXl),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.gutterLg,
                            vertical: AppSpacing.gutterMd,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(
                                    alpha: 0.1,
                                  ),
                                  borderRadius: AppRadii.baseRadius,
                                ),
                                child: const Icon(
                                  Icons.timer_outlined,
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
                                      'Timer Diskusi',
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    Text(
                                      state.useTimer
                                          ? 'Aktif (02:00 per ronde)'
                                          : 'Nonaktif (diskusi bebas tanpa batas waktu)',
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
                      const SizedBox(height: AppSpacing.gutterXl),
                      const _SectionHeader(
                        title: 'Paket Kata Rahasia',
                        trailing: 'Pilih 1 dek',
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
                              childAspectRatio: 1.7,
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
                    onPressed: canStart
                        ? () {
                            SfxService.instance.play(SfxCue.shareSecretWord);
                            _startGame(cubit);
                          }
                        : null,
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
        Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(
            color: AppColors.primary,
            borderRadius: AppRadii.mdRadius,
          ),
          child: const Icon(
            Icons.visibility_off_outlined,
            color: AppColors.onPrimary,
            size: 22,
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
                'Siapkan meja & peran sebelum ronde dimulai',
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

class _TableSummaryCard extends StatelessWidget {
  final int totalPlayers;
  final int civilianCount;
  final int undercoverCount;
  final int mrWhiteCount;

  const _TableSummaryCard({
    required this.totalPlayers,
    required this.civilianCount,
    required this.undercoverCount,
    required this.mrWhiteCount,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final segments = <(int count, Color color)>[
      if (civilianCount > 0) (civilianCount, AppColors.primary),
      if (undercoverCount > 0 && totalPlayers > 0)
        (undercoverCount, AppColors.secondary),
      if (mrWhiteCount > 0 && totalPlayers > 0)
        (mrWhiteCount, AppColors.tertiary),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.gutterLg),
        child: Column(
          children: [
            Row(
              children: [
                const Icon(
                  Icons.groups_outlined,
                  size: 20,
                  color: AppColors.primary,
                ),
                const SizedBox(width: AppSpacing.gutterSm),
                Expanded(
                  child: Text(
                    'Ringkasan Meja',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: AppRadii.fullRadius,
                  ),
                  child: Text(
                    '$totalPlayers Pemain',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.gutterMd),
            ClipRRect(
              borderRadius: AppRadii.fullRadius,
              child: SizedBox(
                height: 8,
                child: segments.isEmpty
                    ? Container(color: AppColors.surfaceContainerHigh)
                    : Row(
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
            const SizedBox(height: AppSpacing.gutterMd),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _LegendItem(
                  color: AppColors.primary,
                  label: '$civilianCount Civilian',
                ),
                _LegendItem(
                  color: AppColors.secondary,
                  label: '$undercoverCount Undercover',
                ),
                _LegendItem(
                  color: AppColors.tertiary,
                  label: '$mrWhiteCount Mr. White',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendItem({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppColors.onSurfaceVariant,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String? trailing;

  const _SectionHeader({required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        if (trailing != null)
          Text(
            trailing!,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.onSurfaceVariant,
              fontSize: 12,
            ),
          ),
      ],
    );
  }
}

class _PlayerPillChip extends StatelessWidget {
  final String name;
  final Color avatarColor;
  final VoidCallback onRemove;

  const _PlayerPillChip({
    required this.name,
    required this.avatarColor,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 5, 8, 5),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: AppRadii.fullRadius,
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PlayerAvatar(
            name: name,
            backgroundColor: avatarColor,
            foregroundColor: AppColors.onPrimary,
            size: 24,
          ),
          const SizedBox(width: AppSpacing.gutterSm),
          Text(
            name,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(width: 6),
          InkWell(
            onTap: onRemove,
            borderRadius: AppRadii.fullRadius,
            child: const Padding(
              padding: EdgeInsets.all(2),
              child: Icon(
                Icons.close,
                size: 15,
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleCompositionCard extends StatelessWidget {
  final IconData icon;
  final Color accentColor;
  final String title;
  final String subtitle;
  final Widget trailing;

  const _RoleCompositionCard({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.subtitle,
    required this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.gutterLg,
          vertical: AppSpacing.gutterMd,
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.12),
                borderRadius: AppRadii.baseRadius,
              ),
              child: Icon(icon, color: accentColor, size: 22),
            ),
            const SizedBox(width: AppSpacing.gutterMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: title == 'Civilian'
                          ? AppColors.onSurface
                          : accentColor,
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
            const SizedBox(width: AppSpacing.gutterSm),
            trailing,
          ],
        ),
      ),
    );
  }
}

class _RoleStepper extends StatelessWidget {
  final int value;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;

  const _RoleStepper({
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
