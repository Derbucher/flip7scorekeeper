class Player {
  final String id;
  final String name;
  final List<int> roundScores;

  Player({
    required this.id,
    required this.name,
    List<int>? roundScores,
  }) : roundScores = roundScores ?? [];

  int get totalScore => roundScores.fold(0, (sum, s) => sum + s);

  Player copyWith({
    String? id,
    String? name,
    List<int>? roundScores,
  }) {
    return Player(
      id: id ?? this.id,
      name: name ?? this.name,
      roundScores: roundScores ?? List<int>.from(this.roundScores),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'roundScores': roundScores,
      };

  factory Player.fromJson(Map<String, dynamic> json) => Player(
        id: json['id'] as String,
        name: json['name'] as String,
        roundScores: (json['roundScores'] as List<dynamic>)
            .map((e) => e as int)
            .toList(),
      );
}
