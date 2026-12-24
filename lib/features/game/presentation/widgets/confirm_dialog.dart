import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';

Future<bool> showLeaveRoomConfirmDialog(
  BuildContext context, {
  bool isInGame = true,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => AlertDialog(
      title: const Text('Keluar dari Room?'),
      content: Text(
        isInGame
            ? 'Permainan masih berlangsung. Jika keluar sekarang, kamu akan dihapus dari room dan permainan dapat disesuaikan untuk pemain lain.'
            : 'Yakin ingin keluar dari room tunggu ini? Kamu perlu kode room jika ingin bergabung kembali.',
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
          child: const Text('Ya, Keluar'),
        ),
      ],
    ),
  );
  return result == true;
}

Future<bool> showReturnToLobbyConfirmDialog(BuildContext context) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => AlertDialog(
      title: const Text('Kembali ke Lobby?'),
      content: const Text(
        'Progres ronde saat ini akan dihentikan dan kamu akan kembali ke lobby utama. Yakin?',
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
          child: const Text('Ya, Kembali'),
        ),
      ],
    ),
  );
  return result == true;
}
