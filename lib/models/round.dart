class Round {
  final int roundNumber;
  final Map<String, int> scores; // playerId -> score
  final bool isFinaleRound;

  Round({
    required this.roundNumber,
    required this.scores,
    this.isFinaleRound = false,
  });

  Round copyWith({
    int? roundNumber,
    Map<String, int>? scores,
    bool? isFinaleRound,
  }) {
    return Round(
      roundNumber: roundNumber ?? this.roundNumber,
      scores: scores ?? Map<String, int>.from(this.scores),
      isFinaleRound: isFinaleRound ?? this.isFinaleRound,
    );
  }

  Map<String, dynamic> toJson() => {
        'roundNumber': roundNumber,
        'scores': scores,
        'isFinaleRound': isFinaleRound,
      };

  factory Round.fromJson(Map<String, dynamic> json) => Round(
        roundNumber: json['roundNumber'] as int,
        scores: (json['scores'] as Map<String, dynamic>).map(
          (k, v) => MapEntry(k, v as int),
        ),
        isFinaleRound: json['isFinaleRound'] as bool? ?? false,
      );
}
