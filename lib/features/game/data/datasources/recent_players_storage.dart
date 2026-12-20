import 'package:shared_preferences/shared_preferences.dart';

class RecentPlayersStorage {
  static const _key = 'bindala_undercover_recent_players_v1';
  static const _maxItems = 15;

  Future<List<String>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key) ?? const [];
    return _normalize(raw);
  }

  Future<List<String>> recordPlayers(Iterable<String> names) async {
    final current = await load();
    final merged = <String>[];
    final seen = <String>{};

    void addIfValid(String value) {
      final trimmed = value.trim();
      if (trimmed.isEmpty) return;
      final key = trimmed.toLowerCase();
      if (seen.add(key)) {
        merged.add(trimmed);
      }
    }

    for (final name in names) {
      addIfValid(name);
    }
    for (final name in current) {
      addIfValid(name);
    }

    final capped = merged.take(_maxItems).toList(growable: false);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, capped);
    return capped;
  }

  Future<List<String>> removePlayer(String name) async {
    final target = name.trim().toLowerCase();
    final current = await load();
    final updated = current
        .where((item) => item.trim().toLowerCase() != target)
        .toList(growable: false);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, updated);
    return updated;
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }

  List<String> _normalize(List<String> items) {
    final result = <String>[];
    final seen = <String>{};
    for (final item in items) {
      final trimmed = item.trim();
      if (trimmed.isEmpty) continue;
      if (seen.add(trimmed.toLowerCase())) {
        result.add(trimmed);
      }
    }
    return result.take(_maxItems).toList(growable: false);
  }
}
