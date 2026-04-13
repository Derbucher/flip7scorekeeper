import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/game.dart';

class StorageService {
  static const _activeGameKey = 'active_game';
  static const _historyKey = 'game_history';
  static const _savedNamesKey = 'saved_player_names';

  // ── Active Game ──────────────────────────────────────────────────────────

  Future<void> saveActiveGame(Game game) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_activeGameKey, jsonEncode(game.toJson()));
  }

  Future<Game?> loadActiveGame() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_activeGameKey);
    if (raw == null) return null;
    try {
      return Game.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> clearActiveGame() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_activeGameKey);
  }

  // ── Game History ─────────────────────────────────────────────────────────

  Future<List<Game>> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_historyKey);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => Game.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveHistory(List<Game> games) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _historyKey,
      jsonEncode(games.map((g) => g.toJson()).toList()),
    );
  }

  Future<void> addToHistory(Game game) async {
    final history = await loadHistory();
    // Insert newest first
    history.insert(0, game);
    await saveHistory(history);
  }

  Future<void> removeFromHistory(String gameId) async {
    final history = await loadHistory();
    history.removeWhere((g) => g.id == gameId);
    await saveHistory(history);
  }

  // ── Saved Player Names ───────────────────────────────────────────────────

  Future<List<String>> loadSavedNames() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_savedNamesKey) ?? [];
  }

  Future<void> addSavedName(String name) async {
    final names = await loadSavedNames();
    if (!names.contains(name)) {
      names.add(name);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_savedNamesKey, names);
    }
  }

  Future<void> removeSavedName(String name) async {
    final names = await loadSavedNames();
    names.remove(name);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_savedNamesKey, names);
  }

  Future<void> saveSavedNames(List<String> names) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_savedNamesKey, names);
  }
}
