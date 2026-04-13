import 'player.dart';
import 'round.dart';

enum GameVersion { flip7, vengeance }

class Game {
  final String id;
  final GameVersion version;
  final List<Player> players;
  final int targetScore;
  final List<Round> rounds;
  final bool isComplete;
  final List<String> winnerIds; // supports ties
  final DateTime createdAt;

  Game({
    required this.id,
    required this.version,
    required this.players,
    required this.targetScore,
    List<Round>? rounds,
    this.isComplete = false,
    List<String>? winnerIds,
    DateTime? createdAt,
  })  : rounds = rounds ?? [],
        winnerIds = winnerIds ?? [],
        createdAt = createdAt ?? DateTime.now();

  List<Player> get winners =>
      players.where((p) => winnerIds.contains(p.id)).toList();

  int get currentRoundNumber => rounds.length + 1;

  bool get canUndo => rounds.isNotEmpty && !isComplete;

  Game copyWith({
    String? id,
    GameVersion? version,
    List<Player>? players,
    int? targetScore,
    List<Round>? rounds,
    bool? isComplete,
    List<String>? winnerIds,
    DateTime? createdAt,
  }) {
    return Game(
      id: id ?? this.id,
      version: version ?? this.version,
      players: players ?? this.players.map((p) => p.copyWith()).toList(),
      targetScore: targetScore ?? this.targetScore,
      rounds: rounds ?? this.rounds.map((r) => r.copyWith()).toList(),
      isComplete: isComplete ?? this.isComplete,
      winnerIds: winnerIds ?? List<String>.from(this.winnerIds),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'version': version.name,
        'players': players.map((p) => p.toJson()).toList(),
        'targetScore': targetScore,
        'rounds': rounds.map((r) => r.toJson()).toList(),
        'isComplete': isComplete,
        'winnerIds': winnerIds,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Game.fromJson(Map<String, dynamic> json) => Game(
        id: json['id'] as String,
        version: GameVersion.values.firstWhere(
          (v) => v.name == json['version'],
          orElse: () => GameVersion.flip7,
        ),
        players: (json['players'] as List<dynamic>)
            .map((e) => Player.fromJson(e as Map<String, dynamic>))
            .toList(),
        targetScore: json['targetScore'] as int,
        rounds: (json['rounds'] as List<dynamic>)
            .map((e) => Round.fromJson(e as Map<String, dynamic>))
            .toList(),
        isComplete: json['isComplete'] as bool? ?? false,
        winnerIds: (json['winnerIds'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            [],
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}
