import 'package:flutter/foundation.dart';
import '../models/game.dart';
import '../services/storage_service.dart';

class HistoryProvider extends ChangeNotifier {
  final StorageService _storage;
  List<Game> _history = [];
  List<String> _savedNames = [];
  bool _isLoading = false;

  HistoryProvider(this._storage);

  List<Game> get history => List.unmodifiable(_history);
  List<String> get savedNames => List.unmodifiable(_savedNames);
  bool get isLoading => _isLoading;

  Future<void> init() async {
    _isLoading = true;
    notifyListeners();
    _history = await _storage.loadHistory();
    _savedNames = await _storage.loadSavedNames();
    _isLoading = false;
    notifyListeners();
  }

  Future<void> refresh() async {
    _history = await _storage.loadHistory();
    _savedNames = await _storage.loadSavedNames();
    notifyListeners();
  }

  Future<void> deleteGame(String gameId) async {
    await _storage.removeFromHistory(gameId);
    _history.removeWhere((g) => g.id == gameId);
    notifyListeners();
  }

  Future<void> removeSavedName(String name) async {
    await _storage.removeSavedName(name);
    _savedNames.remove(name);
    notifyListeners();
  }

  Future<void> saveSavedNames(List<String> names) async {
    await _storage.saveSavedNames(names);
    _savedNames = names;
    notifyListeners();
  }
}
