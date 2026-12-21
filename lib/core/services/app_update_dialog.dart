import 'package:bindala_undercover/core/services/app_update_service.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> checkAppUpdateDialog(
  BuildContext context, {
  required AppUpdateService service,
  bool silentIfUpToDate = true,
}) async {
  try {
    final info = await service.checkForUpdate();
    if (!context.mounted) return;

    if (info == null) {
      if (!silentIfUpToDate) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal memeriksa pembaruan.')),
        );
      }
      return;
    }

    if (!info.hasUpdate) {
      if (!silentIfUpToDate) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Aplikasi sudah versi terbaru (v${info.currentVersion}).',
            ),
          ),
        );
      }
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Pembaruan Tersedia (v${info.latestVersion})'),
        content: SingleChildScrollView(
          child: Text(
            info.releaseNotes.isNotEmpty ? info.releaseNotes : 'Versi baru sudah tersedia. Unduh sekarang untuk mendapatkan perbaikan dan fitur terbaru.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Nanti'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final target = (info.apkDownloadUrl?.isNotEmpty == true)
                  ? info.apkDownloadUrl!
                  : info.releaseUrl;
              final uri = Uri.tryParse(target);
              if (uri == null) return;
              await launchUrl(uri, mode: LaunchMode.externalApplication);
            },
            child: const Text('Unduh APK'),
          ),
        ],
      ),
    );
  } catch (e, st) {
    if (kDebugMode) {
      debugPrint('checkAppUpdateDialog error: $e\n$st');
    }
    if (!silentIfUpToDate && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal memeriksa pembaruan.')),
      );
    }
  }
}
