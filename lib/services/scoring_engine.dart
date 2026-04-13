import '../models/game.dart';

class RoundScoreInput {
  /// For base Flip 7: number cards 0–12 selected (set of values, each once)
  /// For Vengeance: number cards 0–13, with lucky13 allowing a second 13
  final List<int> numberCards;
  final bool hasLucky13; // Vengeance only: second 13 in hand
  final bool hasX2; // Base only
  final bool hasDivide2; // Vengeance only
  final List<int> bonusCards; // Base: +2/+4/+6/+8/+10
  final List<int> penaltyCards; // Vengeance: -2/-4/-6/-8/-10

  const RoundScoreInput({
    this.numberCards = const [],
    this.hasLucky13 = false,
    this.hasX2 = false,
    this.hasDivide2 = false,
    this.bonusCards = const [],
    this.penaltyCards = const [],
  });

  int get cardCount => numberCards.length + (hasLucky13 ? 1 : 0);
}

class ScoringEngine {
  static int calculate(RoundScoreInput input, GameVersion version) {
    if (version == GameVersion.flip7) {
      return _calculateBase(input);
    } else {
      return _calculateVengeance(input);
    }
  }

  static int _calculateBase(RoundScoreInput input) {
    // Step 1: sum number cards
    int score = input.numberCards.fold(0, (sum, c) => sum + c);

    // Step 2: apply x2
    if (input.hasX2) score *= 2;

    // Step 3: add bonus cards
    for (final b in input.bonusCards) {
      score += b;
    }

    // Step 4: flip 7 bonus — exactly 7 number cards
    if (input.numberCards.length == 7) score += 15;

    return score;
  }

  static int _calculateVengeance(RoundScoreInput input) {
    final cardCount = input.numberCards.length + (input.hasLucky13 ? 1 : 0);
    final hasZero = input.numberCards.contains(0);

    // If holding a 0 and fewer than 7 cards → score = 0
    if (hasZero && cardCount < 7) return 0;

    // Step 1: sum number cards (13 counted twice if lucky13)
    int score = input.numberCards.fold(0, (sum, c) => sum + c);
    if (input.hasLucky13) score += 13;

    // Step 2: apply /2 (floor)
    if (input.hasDivide2) score = (score / 2).floor();

    // Step 3: subtract penalty cards
    for (final p in input.penaltyCards) {
      score -= p;
    }

    // Step 4: floor at 0
    if (score < 0) score = 0;

    // Step 5: flip 7 bonus — exactly 7 cards total
    if (cardCount == 7) score += 15;

    return score;
  }

  /// Available number cards per version
  static List<int> numberCardValues(GameVersion version) {
    if (version == GameVersion.flip7) {
      return List.generate(13, (i) => i); // 0–12
    } else {
      return List.generate(14, (i) => i); // 0–13
    }
  }

  static const List<int> baseBonusValues = [2, 4, 6, 8, 10];
  static const List<int> vengeancePenaltyValues = [2, 4, 6, 8, 10];
}
