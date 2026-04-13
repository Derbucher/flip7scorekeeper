import 'package:flutter/material.dart';
import '../models/game.dart';
import '../models/player.dart';
import '../utils/theme.dart';

class WinnerScreen extends StatefulWidget {
  final Game game;

  const WinnerScreen({super.key, required this.game});

  @override
  State<WinnerScreen> createState() => _WinnerScreenState();
}

class _WinnerScreenState extends State<WinnerScreen>
    with TickerProviderStateMixin {
  late AnimationController _confettiController;
  late AnimationController _revealController;
  late Animation<double> _scaleAnim;
  late Animation<double> _fadeAnim;
  bool _showScoreboard = false;

  @override
  void initState() {
    super.initState();

    _revealController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _confettiController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    );

    _scaleAnim = CurvedAnimation(
      parent: _revealController,
      curve: Curves.elasticOut,
    );

    _fadeAnim = CurvedAnimation(
      parent: _revealController,
      curve: Curves.easeIn,
    );

    // Start animations with a short delay
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) {
        _revealController.forward();
        _confettiController.forward();
      }
    });

    Future.delayed(const Duration(milliseconds: 1200), () {
      if (mounted) setState(() => _showScoreboard = true);
    });
  }

  @override
  void dispose() {
    _revealController.dispose();
    _confettiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final game = widget.game;
    final winners = game.winners;
    final isTie = winners.length > 1;
    final bgColor = theme.scaffoldBackgroundColor;

    // Sort players by score for final scoreboard
    final sortedPlayers = List<Player>.from(game.players)
      ..sort((a, b) => b.totalScore.compareTo(a.totalScore));

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: bgColor,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const SizedBox(height: 20),

                // Animated winner announcement
                ScaleTransition(
                  scale: _scaleAnim,
                  child: FadeTransition(
                    opacity: _fadeAnim,
                    child: Column(
                      children: [
                        // Trophy / crown
                        Text(
                          isTie ? '🤝' : '🏆',
                          style: const TextStyle(fontSize: 80),
                        ),
                        const SizedBox(height: 16),

                        Text(
                          isTie ? 'IT\'S A TIE!' : 'WINNER!',
                          style: theme.textTheme.displayLarge?.copyWith(
                            color: theme.colorScheme.secondary,
                            fontSize: 48,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 4,
                            shadows: [
                              Shadow(
                                color: theme.colorScheme.secondary.withValues(alpha: 0.6),
                                blurRadius: 20,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Winner name(s)
                        ...winners.map((w) => _WinnerNameCard(
                              player: w,
                              isTie: isTie,
                            )),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 32),

                // Game stats
                _buildGameStats(context, game),

                const SizedBox(height: 24),

                // Final scoreboard
                AnimatedOpacity(
                  opacity: _showScoreboard ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 500),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'FINAL SCORES',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: Colors.white54,
                          letterSpacing: 3,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...sortedPlayers.asMap().entries.map((entry) {
                        final rank = entry.key + 1;
                        final player = entry.value;
                        final isWinner = winners.any((w) => w.id == player.id);
                        return _FinalScoreRow(
                          rank: rank,
                          player: player,
                          isWinner: isWinner,
                          totalRounds: game.rounds.length,
                        );
                      }),
                    ],
                  ),
                ),

                const SizedBox(height: 32),

                // Action buttons
                AnimatedOpacity(
                  opacity: _showScoreboard ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 600),
                  child: Column(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () => _goHome(context),
                          icon: const Icon(Icons.home_rounded),
                          label: const Text('BACK TO HOME'),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            textStyle: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGameStats(BuildContext context, Game game) {
    final versionLabel =
        game.version == GameVersion.vengeance ? 'With a Vengeance' : 'Flip 7';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _StatCell(
              label: 'VERSION',
              value: versionLabel,
              icon: Icons.style_rounded,
            ),
            _StatCell(
              label: 'ROUNDS',
              value: '${game.rounds.length}',
              icon: Icons.repeat_rounded,
            ),
            _StatCell(
              label: 'PLAYERS',
              value: '${game.players.length}',
              icon: Icons.group_rounded,
            ),
            _StatCell(
              label: 'TARGET',
              value: '${game.targetScore}',
              icon: Icons.flag_rounded,
            ),
          ],
        ),
      ),
    );
  }

  void _goHome(BuildContext context) {
    Navigator.popUntil(context, (route) => route.isFirst);
  }
}

class _WinnerNameCard extends StatelessWidget {
  final Player player;
  final bool isTie;

  const _WinnerNameCard({required this.player, required this.isTie});

  @override
  Widget build(BuildContext context) {
    final secondary = Theme.of(context).colorScheme.secondary;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            secondary.withValues(alpha: 0.3),
            secondary.withValues(alpha: 0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: secondary, width: 2),
        boxShadow: [
          BoxShadow(
            color: secondary.withValues(alpha: 0.3),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            player.name,
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              letterSpacing: 1,
            ),
          ),
          Text(
            '${player.totalScore} pts',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: secondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _FinalScoreRow extends StatelessWidget {
  final int rank;
  final Player player;
  final bool isWinner;
  final int totalRounds;

  const _FinalScoreRow({
    required this.rank,
    required this.player,
    required this.isWinner,
    required this.totalRounds,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Color rankColor;
    if (rank == 1) rankColor = theme.colorScheme.secondary;
    else if (rank == 2) rankColor = Colors.white60;
    else if (rank == 3) rankColor = theme.colorScheme.secondary.withValues(alpha: 0.65);
    else rankColor = Colors.white30;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isWinner
            ? theme.colorScheme.secondary.withValues(alpha: 0.15)
            : Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isWinner ? theme.colorScheme.secondary : Colors.white12,
          width: isWinner ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 30,
            child: Text(
              '#$rank',
              style: TextStyle(
                color: rankColor,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              player.name,
              style: theme.textTheme.titleMedium?.copyWith(
                color: isWinner ? Colors.white : Colors.white70,
              ),
            ),
          ),
          // Per-round scores (condensed)
          if (totalRounds <= 8)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Wrap(
                spacing: 4,
                children: player.roundScores.map((s) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: s > 0 ? Colors.white10 : Colors.transparent,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '$s',
                      style: TextStyle(
                        fontSize: 11,
                        color: s > 0 ? Colors.white54 : Colors.white24,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          Text(
            '${player.totalScore}',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: isWinner ? theme.colorScheme.secondary : Colors.white70,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _StatCell({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: Colors.white38, size: 18),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
            color: Colors.white,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            color: Colors.white38,
            letterSpacing: 1,
          ),
        ),
      ],
    );
  }
}
