import 'package:shared_preferences/shared_preferences.dart';

class SavedGameSettings {
  final int playerCount;
  final int undercoverCount;
  final int mrWhiteCount;
  final bool useTimer;
  final String? selectedCategory;
  final int totalRounds;

  const SavedGameSettings({
    required this.playerCount,
    required this.undercoverCount,
    required this.mrWhiteCount,
    required this.useTimer,
    this.selectedCategory,
    this.totalRounds = 3,
  });
}

class GameSettingsStorage {
  static const _playerCountKey = 'bindala_undercover_player_count_v1';
  static const _undercoverCountKey = 'bindala_undercover_undercover_count_v1';
  static const _mrWhiteCountKey = 'bindala_undercover_mr_white_count_v1';
  static const _useTimerKey = 'bindala_undercover_use_timer_v1';
  static const _selectedCategoryKey = 'bindala_undercover_selected_category_v1';
  static const _totalRoundsKey = 'bindala_undercover_total_rounds_v1';

  Future<SavedGameSettings?> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final hasAny =
          prefs.containsKey(_playerCountKey) ||
          prefs.containsKey(_undercoverCountKey) ||
          prefs.containsKey(_mrWhiteCountKey) ||
          prefs.containsKey(_useTimerKey) ||
          prefs.containsKey(_selectedCategoryKey) ||
          prefs.containsKey(_totalRoundsKey);
      if (!hasAny) return null;

      final playerCount = (prefs.getInt(_playerCountKey) ?? 4).clamp(3, 12);
      final maxInfiltrators = playerCount - 1;
      final undercoverCount = (prefs.getInt(_undercoverCountKey) ?? 1).clamp(
        1,
        maxInfiltrators,
      );
      var mrWhiteCount = (prefs.getInt(_mrWhiteCountKey) ?? 1).clamp(0, 3);
      if (undercoverCount + mrWhiteCount > maxInfiltrators) {
        mrWhiteCount = (maxInfiltrators - undercoverCount).clamp(0, 3);
      }

      final totalRounds = (prefs.getInt(_totalRoundsKey) ?? 3).clamp(1, 10);

      return SavedGameSettings(
        playerCount: playerCount,
        undercoverCount: undercoverCount,
        mrWhiteCount: mrWhiteCount,
        useTimer: prefs.getBool(_useTimerKey) ?? true,
        selectedCategory: prefs.getString(_selectedCategoryKey),
        totalRounds: totalRounds,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> save(SavedGameSettings settings) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_playerCountKey, settings.playerCount);
      await prefs.setInt(_undercoverCountKey, settings.undercoverCount);
      await prefs.setInt(_mrWhiteCountKey, settings.mrWhiteCount);
      await prefs.setBool(_useTimerKey, settings.useTimer);
      await prefs.setInt(_totalRoundsKey, settings.totalRounds.clamp(1, 10));
      if (settings.selectedCategory != null &&
          settings.selectedCategory!.trim().isNotEmpty) {
        await prefs.setString(_selectedCategoryKey, settings.selectedCategory!);
      }
    } catch (_) {
      // Aman: jangan sampai gagal simpan preferensi mengganggu alur game.
    }
  }
}
