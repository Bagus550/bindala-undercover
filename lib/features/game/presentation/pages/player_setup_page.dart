import 'package:bindala_undercover/core/services/sfx_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../data/datasources/recent_players_storage.dart';
import '../../domain/usecases/start_game_usecase.dart';
import '../bloc/game_cubit.dart';
import '../bloc/game_state.dart';
import '../widgets/game_page_header.dart';
import '../widgets/player_avatar.dart';
import '../widgets/sticky_action_bar.dart';

class PlayerSetupPage extends StatefulWidget {
  const PlayerSetupPage({super.key});

  @override
  State<PlayerSetupPage> createState() => _PlayerSetupPageState();
}

class _PlayerSetupPageState extends State<PlayerSetupPage> {
  final RecentPlayersStorage _recentStorage = RecentPlayersStorage();
  final TextEditingController _nameController = TextEditingController();
  final FocusNode _nameFocusNode = FocusNode();

  final List<PlayerProfileInput> _enteredProfiles = [];
  List<String> _recentPlayers = [];
  int _avatarVariant = 0;
  String? _validationError;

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
    _nameFocusNode.dispose();
    super.dispose();
  }

  PlayerAvatarStyle _currentAvatarStyle(String rawName, int currentIndex) {
    final seedName = rawName.trim().isNotEmpty
        ? rawName.trim()
        : 'Pemain ${currentIndex + 1}';
    return PlayerAvatar.generateForName(seedName, variant: _avatarVariant);
  }

  void _shuffleAvatarStyle() {
    SfxService.instance.play(SfxCue.subtleTick);
    setState(() {
      _avatarVariant += 1;
    });
  }

  void _selectRecentName(String name) {
    SfxService.instance.play(SfxCue.subtleTick);
    setState(() {
      _nameController.text = name;
      _nameController.selection = TextSelection.fromPosition(
        TextPosition(offset: name.length),
      );
      _validationError = null;
    });
  }

  Future<void> _submitCurrentPlayer(
    GameCubit cubit,
    int totalPlayers,
  ) async {
    final trimmed = _nameController.text.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _validationError = 'Nama pemain tidak boleh kosong.';
      });
      return;
    }

    final duplicate = _enteredProfiles.any(
      (p) => p.name.trim().toLowerCase() == trimmed.toLowerCase(),
    );
    if (duplicate) {
      setState(() {
        _validationError = 'Nama "$trimmed" sudah dipakai pemain sebelumnya.';
      });
      return;
    }

    final currentIndex = _enteredProfiles.length;
    final avatarStyle = _currentAvatarStyle(trimmed, currentIndex);
    final profile = PlayerProfileInput(
      name: trimmed,
      avatarEmoji: avatarStyle.emoji,
      avatarColorValue: avatarStyle.backgroundColor.toARGB32(),
    );

    final isLastPlayer = currentIndex + 1 >= totalPlayers;
    if (!isLastPlayer) {
      SfxService.instance.play(SfxCue.cardFlip);
      setState(() {
        _enteredProfiles.add(profile);
        _nameController.clear();
        _avatarVariant = 0;
        _validationError = null;
      });
      _nameFocusNode.requestFocus();
      return;
    }

    final allProfiles = [..._enteredProfiles, profile];
    final names = allProfiles.map((p) => p.name).toList();
    await _recentStorage.recordPlayers(names);
    if (!mounted) return;
    await cubit.startGame(names, playerProfiles: allProfiles);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocBuilder<GameCubit, GameState>(
      builder: (context, state) {
        final cubit = context.read<GameCubit>();
        final totalPlayers = state.playerCount;
        final currentIndex = _enteredProfiles.length.clamp(0, totalPlayers - 1);
        final isLastPlayer = currentIndex + 1 >= totalPlayers;
        final currentName = _nameController.text.trim();
        final previewStyle = _currentAvatarStyle(currentName, currentIndex);
        final availableRecent = _recentPlayers.where((recent) {
          final lower = recent.trim().toLowerCase();
          return !_enteredProfiles.any(
            (p) => p.name.trim().toLowerCase() == lower,
          );
        }).toList();

        return Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                GamePageHeader(
                  onBack: () {
                    SfxService.instance.play(SfxCue.subtleTick);
                    cubit.returnToLobby();
                  },
                  eyebrow: 'Pass & Play',
                  title: 'Pemain ${currentIndex + 1} dari $totalPlayers',
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: AppRadii.fullRadius,
                    ),
                    child: Text(
                      '${currentIndex + 1}/$totalPlayers',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.gutterLg,
                  ),
                  child: ClipRRect(
                    borderRadius: AppRadii.fullRadius,
                    child: LinearProgressIndicator(
                      value: (currentIndex + 1) / totalPlayers,
                      minHeight: 6,
                      backgroundColor: AppColors.surfaceContainerHigh,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(AppSpacing.gutterLg),
                    children: [
                      const SizedBox(height: AppSpacing.gutterMd),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 260),
                        switchInCurve: Curves.easeOutBack,
                        switchOutCurve: Curves.easeInCubic,
                        child: Column(
                          key: ValueKey('player_setup_$currentIndex'),
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: previewStyle.backgroundColor
                                      .withValues(alpha: 0.35),
                                  width: 2.5,
                                ),
                              ),
                              child: PlayerAvatar(
                                name: currentName.isEmpty
                                    ? 'P${currentIndex + 1}'
                                    : currentName,
                                emoji: previewStyle.emoji,
                                backgroundColor: previewStyle.backgroundColor,
                                foregroundColor: AppColors.onPrimary,
                                size: 88,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.gutterSm),
                            TextButton.icon(
                              onPressed: _shuffleAvatarStyle,
                              icon: const Icon(Icons.shuffle, size: 16),
                              label: const Text('Acak Warna & Emoji'),
                            ),
                            const SizedBox(height: AppSpacing.gutterSm),
                            Text(
                              currentName.isEmpty
                                  ? 'Giliran Pemain ${currentIndex + 1}'
                                  : currentName,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Isi namamu sendiri, profil otomatis dibuat, lalu oper HP ke pemain berikutnya.',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.gutterXl),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.gutterLg),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Nama Pemain',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.gutterSm),
                              TextField(
                                controller: _nameController,
                                focusNode: _nameFocusNode,
                                autofocus: true,
                                textCapitalization: TextCapitalization.words,
                                textInputAction: isLastPlayer
                                    ? TextInputAction.done
                                    : TextInputAction.next,
                                onChanged: (_) => setState(() {
                                  _validationError = null;
                                }),
                                onSubmitted: (_) =>
                                    _submitCurrentPlayer(cubit, totalPlayers),
                                decoration: InputDecoration(
                                  hintText:
                                      'Contoh: Pemain ${currentIndex + 1}',
                                  errorText: _validationError,
                                ),
                              ),
                              if (availableRecent.isNotEmpty) ...[
                                const SizedBox(height: AppSpacing.gutterMd),
                                Text(
                                  'Pilih Cepat (Recent)',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: AppColors.onSurfaceVariant,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.gutterXs),
                                Wrap(
                                  spacing: AppSpacing.gutterSm,
                                  runSpacing: AppSpacing.gutterXs,
                                  children: availableRecent.map((name) {
                                    final style = PlayerAvatar.generateForName(
                                      name,
                                    );
                                    return ActionChip(
                                      avatar: Text(style.emoji),
                                      label: Text(name),
                                      onPressed: () => _selectRecentName(name),
                                      backgroundColor:
                                          AppColors.surfaceContainerLow,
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
                            ],
                          ),
                        ),
                      ),
                      if (_enteredProfiles.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.gutterLg),
                        Text(
                          'Sudah Siap (${_enteredProfiles.length})',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: AppColors.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.gutterSm),
                        Wrap(
                          spacing: AppSpacing.gutterSm,
                          runSpacing: AppSpacing.gutterSm,
                          children: _enteredProfiles.map((profile) {
                            return Container(
                              padding: const EdgeInsets.fromLTRB(6, 5, 10, 5),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceContainerLowest,
                                borderRadius: AppRadii.fullRadius,
                                border: Border.all(
                                  color: AppColors.outlineVariant,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  PlayerAvatar(
                                    name: profile.name,
                                    emoji: profile.avatarEmoji,
                                    backgroundColor:
                                        profile.avatarColorValue != null
                                        ? Color(profile.avatarColorValue!)
                                        : AppColors.primary,
                                    foregroundColor: AppColors.onPrimary,
                                    size: 24,
                                  ),
                                  const SizedBox(width: AppSpacing.gutterSm),
                                  Text(
                                    profile.name,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ],
                  ),
                ),
                StickyActionBar(
                  primaryButton: FilledButton.icon(
                    onPressed: state.isLoading
                        ? null
                        : () => _submitCurrentPlayer(cubit, totalPlayers),
                    icon: state.isLoading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.onPrimary,
                            ),
                          )
                        : Icon(
                            isLastPlayer
                                ? Icons.style_outlined
                                : Icons.arrow_forward,
                          ),
                    label: Text(
                      isLastPlayer
                          ? 'Selesai & Bagikan Kata Rahasia'
                          : 'Simpan & Oper ke Pemain Berikutnya',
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
