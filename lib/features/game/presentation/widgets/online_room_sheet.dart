import 'package:bindala_undercover/core/config/server_config.dart';
import 'package:bindala_undercover/core/services/sfx_service.dart';
import 'package:bindala_undercover/core/theme/app_colors.dart';
import 'package:bindala_undercover/core/theme/app_radii.dart';
import 'package:bindala_undercover/core/theme/app_spacing.dart';
import 'package:bindala_undercover/features/game/domain/entities/player_session_models.dart';
import 'package:bindala_undercover/features/game/presentation/bloc/game_cubit.dart';
import 'package:bindala_undercover/features/game/presentation/bloc/game_state.dart';
import 'package:bindala_undercover/features/game/presentation/widgets/player_avatar.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

Future<void> showOnlineRoomSheet(
  BuildContext context, {
  required bool isJoin,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surfaceContainerLowest,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: _OnlineRoomSheet(initialJoin: isJoin),
    ),
  );
}

class _OnlineRoomSheet extends StatefulWidget {
  final bool initialJoin;

  const _OnlineRoomSheet({required this.initialJoin});

  @override
  State<_OnlineRoomSheet> createState() => _OnlineRoomSheetState();
}

class _OnlineRoomSheetState extends State<_OnlineRoomSheet> {
  final _nameController = TextEditingController();
  final _roomCodeController = TextEditingController();
  final _serverUrlController = TextEditingController();
  bool _isJoin = false;
  bool _showServerField = false;
  int _avatarVariant = 0;
  String? _localError;

  @override
  void initState() {
    super.initState();
    _isJoin = widget.initialJoin;
    _serverUrlController.text = ServerConfig.defaultUrl;
    ServerConfig.loadUrl().then((url) {
      if (!mounted) return;
      setState(() => _serverUrlController.text = url);
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _roomCodeController.dispose();
    _serverUrlController.dispose();
    super.dispose();
  }

  PlayerAvatarStyle _previewStyle() {
    final seed = _nameController.text.trim().isNotEmpty
        ? _nameController.text.trim()
        : (_isJoin ? 'Player' : 'Host');
    return PlayerAvatar.generateForName(seed, variant: _avatarVariant);
  }

  Future<void> _submit() async {
    SfxService.instance.play(SfxCue.subtleTick);
    final name = _nameController.text.trim();
    final roomCode = _roomCodeController.text.trim().toUpperCase();
    final serverUrl = ServerConfig.normalizeUrl(_serverUrlController.text);

    if (name.isEmpty) {
      setState(() => _localError = 'Nama pemain tidak boleh kosong.');
      return;
    }
    if (_isJoin && roomCode.length < 4) {
      setState(() => _localError = 'Masukkan kode room yang valid.');
      return;
    }

    setState(() => _localError = null);
    final avatar = _previewStyle();
    final cubit = context.read<GameCubit>();

    final ok = _isJoin
        ? await cubit.joinOnlineRoom(
            roomCode: roomCode,
            playerName: name,
            avatarEmoji: avatar.emoji,
            avatarColorValue: avatar.backgroundColor.toARGB32(),
            serverUrl: serverUrl,
          )
        : await cubit.createOnlineRoom(
            playerName: name,
            avatarEmoji: avatar.emoji,
            avatarColorValue: avatar.backgroundColor.toARGB32(),
            serverUrl: serverUrl,
          );

    if (ok && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final preview = _previewStyle();

    return BlocBuilder<GameCubit, GameState>(
      builder: (context, state) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.gutterLg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text(
                      _isJoin ? 'Gabung Room Online' : 'Buat Room Online',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () {
                        SfxService.instance.play(SfxCue.subtleTick);
                        setState(() => _showServerField = !_showServerField);
                      },
                      tooltip: 'Atur Server URL',
                      icon: const Icon(Icons.dns_outlined, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.gutterSm),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('Buat Room')),
                    ButtonSegment(value: true, label: Text('Gabung')),
                  ],
                  selected: {_isJoin},
                  onSelectionChanged: state.isLoading
                      ? null
                      : (selection) {
                          SfxService.instance.play(SfxCue.subtleTick);
                          setState(() {
                            _isJoin = selection.first;
                            _localError = null;
                          });
                        },
                ),
                const SizedBox(height: AppSpacing.gutterLg),
                Row(
                  children: [
                    PlayerAvatar(
                      name: _nameController.text.trim().isEmpty
                          ? 'P'
                          : _nameController.text.trim(),
                      emoji: preview.emoji,
                      backgroundColor: preview.backgroundColor,
                      foregroundColor: AppColors.onPrimary,
                      size: 52,
                    ),
                    const SizedBox(width: AppSpacing.gutterMd),
                    Expanded(
                      child: TextField(
                        controller: _nameController,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: _isJoin
                            ? TextInputAction.next
                            : TextInputAction.done,
                        onChanged: (_) => setState(() => _localError = null),
                        decoration: const InputDecoration(
                          labelText: 'Nama Kamu',
                          hintText: 'Contoh: Bagus',
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        SfxService.instance.play(SfxCue.subtleTick);
                        setState(() => _avatarVariant += 1);
                      },
                      tooltip: 'Acak Avatar',
                      icon: const Icon(Icons.shuffle, size: 20),
                    ),
                  ],
                ),
                if (_isJoin) ...[
                  const SizedBox(height: AppSpacing.gutterMd),
                  TextField(
                    controller: _roomCodeController,
                    textCapitalization: TextCapitalization.characters,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) => setState(() => _localError = null),
                    decoration: const InputDecoration(
                      labelText: 'Kode Room',
                      hintText: 'Contoh: ABC234',
                    ),
                  ),
                ],
                if (_showServerField) ...[
                  const SizedBox(height: AppSpacing.gutterMd),
                  TextField(
                    controller: _serverUrlController,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                      labelText: 'Server URL',
                      hintText: 'http://10.0.2.2:4000',
                      helperText:
                          'Emulator Android: http://10.0.2.2:4000 · LAN: http://IP-PC:4000',
                    ),
                  ),
                ],
                if (_localError != null) ...[
                  const SizedBox(height: AppSpacing.gutterSm),
                  Text(
                    _localError!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.error,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.gutterLg),
                FilledButton.icon(
                  onPressed: state.isLoading ? null : _submit,
                  icon: state.isLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.onPrimary,
                          ),
                        )
                      : Icon(_isJoin ? Icons.login : Icons.add_box_outlined),
                  label: Text(
                    state.isLoading
                        ? 'Menghubungkan...'
                        : (_isJoin ? 'Gabung Room' : 'Buat Room'),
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

class OnlineLobbyWaitingCard extends StatelessWidget {
  final GameState state;
  final VoidCallback onStartGame;
  final VoidCallback onLeaveRoom;

  const OnlineLobbyWaitingCard({
    super.key,
    required this.state,
    required this.onStartGame,
    required this.onLeaveRoom,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final roomCode = state.roomCode ?? '-';
    final connectedCount = state.players
        .where((p) => state.isPlayerConnected(p.id))
        .length;
    final canStart =
        state.isHost &&
        connectedCount == state.playerCount &&
        connectedCount >= 3 &&
        !state.isLoading;

    final (statusLabel, statusColor) = switch (state.connectionStatus) {
      ConnectionStatus.connected => ('Terhubung', AppColors.primary),
      ConnectionStatus.connecting => ('Menghubungkan...', AppColors.tertiary),
      ConnectionStatus.reconnecting => ('Menyambung ulang...', AppColors.tertiary),
      ConnectionStatus.disconnected => ('Terputus', AppColors.error),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: AppRadii.mdRadius,
            side: const BorderSide(color: AppColors.primary, width: 1.5),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.gutterLg),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Kode Room',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.12),
                        borderRadius: AppRadii.fullRadius,
                      ),
                      child: Text(
                        statusLabel,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.gutterSm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      roomCode,
                      style: theme.textTheme.headlineLarge?.copyWith(
                        letterSpacing: 4,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.gutterSm),
                    IconButton(
                      onPressed: () {
                        SfxService.instance.play(SfxCue.subtleTick);
                        Clipboard.setData(ClipboardData(text: roomCode));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Kode room disalin ke clipboard.'),
                          ),
                        );
                      },
                      tooltip: 'Salin Kode Room',
                      icon: const Icon(Icons.copy_outlined, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${state.selectedCategory} · ${state.undercoverCount} Undercover · ${state.mrWhiteCount} Mr. White · Timer ${state.useTimer ? "Aktif" : "Nonaktif"}',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.gutterLg),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Pemain di Room',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              '$connectedCount/${state.playerCount} siap',
              style: theme.textTheme.labelLarge?.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.gutterSm),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.gutterMd),
            child: Column(
              children: state.players.map((player) {
                final isHost = player.id == state.hostId;
                final isMe = player.id == state.localPlayerId;
                final isConnected = state.isPlayerConnected(player.id);
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      PlayerAvatar(
                        name: player.name,
                        emoji: player.avatarEmoji,
                        backgroundColor: player.avatarColorValue != null
                            ? Color(player.avatarColorValue!)
                            : AppColors.primary,
                        foregroundColor: AppColors.onPrimary,
                        size: 36,
                      ),
                      const SizedBox(width: AppSpacing.gutterMd),
                      Expanded(
                        child: Text(
                          isMe ? '${player.name} (Kamu)' : player.name,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: isConnected
                                ? AppColors.onSurface
                                : AppColors.onSurfaceVariant,
                          ),
                        ),
                      ),
                      if (isHost)
                        Container(
                          margin: const EdgeInsets.only(right: 6),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.12),
                            borderRadius: AppRadii.fullRadius,
                          ),
                          child: Text(
                            'Host',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      Icon(
                        isConnected ? Icons.circle : Icons.circle_outlined,
                        size: 10,
                        color: isConnected
                            ? AppColors.primary
                            : AppColors.error,
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.gutterMd),
        Text(
          state.isHost
              ? (canStart
                    ? 'Semua pemain sudah bergabung! Tekan Mulai untuk membagikan kata.'
                    : 'Menunggu ${state.playerCount - connectedCount} pemain lagi untuk bergabung...')
              : 'Menunggu host memulai permainan...',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: AppColors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.gutterMd),
        TextButton.icon(
          onPressed: onLeaveRoom,
          icon: const Icon(Icons.logout, size: 18, color: AppColors.error),
          label: const Text(
            'Keluar dari Room',
            style: TextStyle(color: AppColors.error),
          ),
        ),
      ],
    );
  }
}
