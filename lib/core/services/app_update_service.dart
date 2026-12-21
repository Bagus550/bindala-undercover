import 'dart:convert';

import 'package:bindala_undercover/core/services/app_update_dialog.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

class AppUpdateInfo {
  final String latestVersion;
  final String currentVersion;
  final String releaseNotes;
  final String releaseUrl;
  final String? apkDownloadUrl;
  final bool hasUpdate;

  const AppUpdateInfo({
    required this.latestVersion,
    required this.currentVersion,
    required this.releaseNotes,
    required this.releaseUrl,
    this.apkDownloadUrl,
    required this.hasUpdate,
  });
}

class AppUpdateConfig {
  static const owner = 'Bagus550';
  static const repo = 'bindala-undercover';

  static const AppUpdateService service = AppUpdateService(
    owner: owner,
    repo: repo,
  );

  static Future<void> checkAuto(BuildContext context) {
    return checkAppUpdateDialog(
      context,
      service: service,
      silentIfUpToDate: true,
    );
  }

  static Future<void> checkManual(BuildContext context) {
    return checkAppUpdateDialog(
      context,
      service: service,
      silentIfUpToDate: false,
    );
  }
}

class AppUpdateService {
  final String owner;
  final String repo;

  const AppUpdateService({required this.owner, required this.repo});

  Future<AppUpdateInfo?> checkForUpdate() async {
    final uri = Uri.https(
      'api.github.com',
      '/repos/$owner/$repo/releases/latest',
    );

    final response = await http
        .get(
          uri,
          headers: {
            'Accept': 'application/vnd.github+json',
            'X-GitHub-Api-Version': '2022-11-28',
            'User-Agent': 'bindala-undercover-app',
          },
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) return null;

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final rawTag = (data['tag_name'] as String? ?? '').trim();
    final latestVersion = rawTag.replaceFirst(RegExp(r'^[vV]'), '');

    final packageInfo = await PackageInfo.fromPlatform();
    final currentVersion = packageInfo.version;

    // Cari aset .apk langsung di dalam release
    String? apkUrl;
    final assets = data['assets'] as List<dynamic>? ?? const [];
    for (final asset in assets) {
      if (asset is Map<String, dynamic>) {
        final name = (asset['name'] as String? ?? '').toLowerCase();
        if (name.endsWith('.apk')) {
          apkUrl = asset['browser_download_url'] as String?;
          break;
        }
      }
    }

    return AppUpdateInfo(
      latestVersion: latestVersion,
      currentVersion: currentVersion,
      releaseNotes: (data['body'] as String? ?? '').trim(),
      releaseUrl: data['html_url'] as String? ?? '',
      apkDownloadUrl: apkUrl,
      hasUpdate: _isNewerVersion(latestVersion, currentVersion),
    );
  }

  /// Membandingkan format semver sederhana: major.minor.patch
  bool _isNewerVersion(String latest, String current) {
    final latestParts = latest
        .split('.')
        .map((e) => int.tryParse(e) ?? 0)
        .toList();
    final currentParts = current
        .split('.')
        .map((e) => int.tryParse(e) ?? 0)
        .toList();

    for (var i = 0; i < 3; i++) {
      final l = i < latestParts.length ? latestParts[i] : 0;
      final c = i < currentParts.length ? currentParts[i] : 0;
      if (l > c) return true;
      if (l < c) return false;
    }
    return false;
  }
}
