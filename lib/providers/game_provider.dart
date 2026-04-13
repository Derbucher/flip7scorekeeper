import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/game.dart';
import '../models/player.dart';
import '../models/round.dart';
import '../services/storage_service.dart';
import '../services/scoring_engine.dart';

class GameProvider extends ChangeNotifier {
  final StorageService _storage;
  Game? _currentGame;
  bool _isLoading = false;

  /// The version currently selected in the Setup screen (or the active game's
  /// version). Drives the app-level theme before a game starts.
  GameVersion _activeVersion = GameVersion.flip7;

  GameProvider(this._storage);

  Game? get currentGame => _currentGame;
  bool get isLoading => _isLoading;
  bool get hasActiveGame => _currentGame != null && !_currentGame!.isComplete;

  /// The version to use for theming. Falls back to the setup selection when
  /// no game is active, otherwise mirrors the current game's version.
  GameVersion get activeVersion =>
      _currentGame?.version ?? _activeVersion;

  /// Called from SetupScreen when the user switches the version toggle.
  void setActiveVersion(GameVersion version) {
    if (_activeVersion == version) return;
    _activeVersion = version;
    notifyListeners();
  }

  // ── Lifecycle ─────────────────────────────────────────────────────────────

  Future<void> init() async {
    _isLoading = true;
    notifyListeners();
    _currentGame = await _storage.loadActiveGame();
    _isLoading = false;
    notifyListeners();
  }

  // ── Game Setup ────────────────────────────────────────────────────────────

  Future<void> startGame({
    required GameVersion version,
    required List<String> playerNames,
    required int targetScore,
  }) async {
    const uuid = Uuid();
    final players = playerNames
        .map((name) => Player(id: uuid.v4(), name: name))
        .toList();

    _currentGame = Game(
      id: uuid.v4(),
      version: version,
      players: players,
      targetScore: targetScore,
    );

    // Save player names for autocomplete
    for (final name in playerNames) {
      await _storage.addSavedName(name);
    }

    await _storage.saveActiveGame(_currentGame!);
    notifyListeners();
  }

  void resumeGame() {
    notifyListeners();
  }

  Future<void> discardActiveGame() async {
    _currentGame = null;
    await _storage.clearActiveGame();
    notifyListeners();
  }

  // ── Round Scoring ─────────────────────────────────────────────────────────

  /// Submit scores for a completed round.
  /// [playerScores] maps playerId -> RoundScoreInput (null = scored 0 / busted)
  Future<bool> submitRound(Map<String, RoundScoreInput?> playerScores) async {
    final game = _currentGame;
    if (game == null || game.isComplete) return false;

    // Calculate each player's score for this round
    final scores = <String, int>{};
    for (final player in game.players) {
      final input = playerScores[player.id];
      if (input == null) {
        scores[player.id] = 0;
      } else {
        scores[player.id] = ScoringEngine.calculate(input, game.version);
      }
    }

    // Build updated players with new round score
    final updatedPlayers = game.players.map((p) {
      final newScores = List<int>.from(p.roundScores)..add(scores[p.id]!);
      return p.copyWith(roundScores: newScores);
    }).toList();

    // Check if any player hits/exceeds target
    final isFinale = updatedPlayers.any((p) => p.totalScore >= game.targetScore);

    final round = Round(
      roundNumber: game.currentRoundNumber,
      scores: scores,
      isFinaleRound: isFinale,
    );

    final updatedRounds = List<Round>.from(game.rounds)..add(round);

    Game updatedGame = game.copyWith(
      players: updatedPlayers,
      rounds: updatedRounds,
      isComplete: isFinale,
    );

    if (isFinale) {
      // Determine winner(s): highest total score among all players
      final maxScore =
          updatedPlayers.map((p) => p.totalScore).reduce((a, b) => a > b ? a : b);
      final winnerIds =
          updatedPlayers.where((p) => p.totalScore == maxScore).map((p) => p.id).toList();
      updatedGame = updatedGame.copyWith(winnerIds: winnerIds);
    }

    _currentGame = updatedGame;
    await _storage.saveActiveGame(_currentGame!);
    notifyListeners();
    return isFinale;
  }

  // ── Undo ──────────────────────────────────────────────────────────────────

  Future<void> undoLastRound() async {
    final game = _currentGame;
    if (game == null || game.rounds.isEmpty) return;

    final updatedRounds = List<Round>.from(game.rounds)..removeLast();

    final updatedPlayers = game.players.map((p) {
      if (p.roundScores.isEmpty) return p;
      final newScores = List<int>.from(p.roundScores)..removeLast();
      return p.copyWith(roundScores: newScores);
    }).toList();

    _currentGame = game.copyWith(
      players: updatedPlayers,
      rounds: updatedRounds,
      isComplete: false,
      winnerIds: [],
    );

    await _storage.saveActiveGame(_currentGame!);
    notifyListeners();
  }

  // ── Finish & Archive ──────────────────────────────────────────────────────

  Future<void> finalizeGame() async {
    final game = _currentGame;
    if (game == null || !game.isComplete) return;
    await _storage.addToHistory(game);
    await _storage.clearActiveGame();
    notifyListeners();
  }

  Future<void> clearCurrentGame() async {
    _currentGame = null;
    await _storage.clearActiveGame();
    notifyListeners();
  }
}
