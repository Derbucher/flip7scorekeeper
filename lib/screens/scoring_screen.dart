import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/game.dart';
import '../models/player.dart';
import '../providers/game_provider.dart';
import 'round_entry_screen.dart';
import 'winner_screen.dart';

class ScoringScreen extends StatelessWidget {
  const ScoringScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameProvider>().currentGame;
    if (game == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final theme = Theme.of(context);
    final isVengeance = game.version == GameVersion.vengeance;
    final appBarColor = theme.colorScheme.primary;
    final versionLabel =
        isVengeance ? 'With a Vengeance' : 'Flip 7';

    // Sort players by total score descending for leaderboard
    final sortedPlayers = List<Player>.from(game.players)
      ..sort((a, b) => b.totalScore.compareTo(a.totalScore));

    return Scaffold(
      appBar: AppBar(
        backgroundColor: appBarColor,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('SCOREBOARD'),
            Text(
              versionLabel,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.normal),
            ),
          ],
        ),
        actions: [
          // Undo button
          if (game.canUndo)
            IconButton(
              icon: const Icon(Icons.undo_rounded),
              tooltip: 'Undo Last Round',
              onPressed: () => _confirmUndo(context),
            ),
          IconButton(
            icon: const Icon(Icons.home_rounded),
            tooltip: 'Home',
            onPressed: () => _confirmExit(context),
          ),
        ],
      ),
      body: Column(
        children: [
          // Target & Round info banner
          _buildInfoBanner(context, game, appBarColor),

          // Finale warning
          if (_isFinaleTriggered(game))
            Container(
              width: double.infinity,
              color: Colors.amber.shade800,
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
              child: Row(
                children: [
                  const Icon(Icons.warning_rounded, color: Colors.white, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    'FINALE ROUND — game ends this round!',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: Colors.white,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),

          // Leaderboard
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(12),
              children: [
                // Player score cards
                ...sortedPlayers.asMap().entries.map((entry) {
                  final rank = entry.key + 1;
                  final player = entry.value;
                  return _PlayerScoreCard(
                    player: player,
                    rank: rank,
                    targetScore: game.targetScore,
                    accentColor: appBarColor,
                    totalRounds: game.rounds.length,
                  );
                }),

                const SizedBox(height: 12),

                // Round history
                if (game.rounds.isNotEmpty) ...[
                  _buildRoundHistorySection(context, game),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          ),

          // Enter Round Scores button
          SafeArea(
            top: false,
            left: false,
            right: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _enterRound(context),
                  icon: const Icon(Icons.edit_rounded, size: 24),
                  label: Text('ENTER ROUND ${game.currentRoundNumber} SCORES'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: appBarColor,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    textStyle: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool _isFinaleTriggered(Game game) {
    if (game.rounds.isEmpty) return false;
    return game.rounds.last.isFinaleRound;
  }

  Widget _buildInfoBanner(
      BuildContext context, Game game, Color accentColor) {
    return Container(
      color: accentColor.withValues(alpha: 0.2),
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _InfoChip(
            icon: Icons.flag_rounded,
            label: 'Target',
            value: '${game.targetScore} pts',
            color: Theme.of(context).colorScheme.secondary,
          ),
          _InfoChip(
            icon: Icons.repeat_rounded,
            label: 'Round',
            value: '${game.rounds.length} played',
            color: Colors.greenAccent,
          ),
          _InfoChip(
            icon: Icons.group_rounded,
            label: 'Players',
            value: '${game.players.length}',
            color: Colors.lightBlueAccent,
          ),
        ],
      ),
    );
  }

  Widget _buildRoundHistorySection(BuildContext context, Game game) {
    final theme = Theme.of(context);
    return ExpansionTile(
      title: Text(
        'ROUND HISTORY',
        style: theme.textTheme.labelLarge?.copyWith(
          color: Colors.white54,
          letterSpacing: 2,
          fontSize: 12,
        ),
      ),
      iconColor: Colors.white54,
      collapsedIconColor: Colors.white38,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowColor: WidgetStateProperty.all(Colors.white10),
            columns: [
              const DataColumn(label: Text('Round', style: TextStyle(color: Colors.white54))),
              ...game.players.map(
                (p) => DataColumn(
                  label: Text(
                    p.name,
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
            rows: game.rounds.map((round) {
              return DataRow(
                color: round.isFinaleRound
                    ? WidgetStateProperty.all(Theme.of(context).colorScheme.secondary.withValues(alpha: 0.15))
                    : null,
                cells: [
                  DataCell(
                    Row(
                      children: [
                        Text(
                          '${round.roundNumber}',
                          style: const TextStyle(
                              color: Colors.white70,
                              fontWeight: FontWeight.bold),
                        ),
                        if (round.isFinaleRound)
                          Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: Icon(Icons.star, color: Theme.of(context).colorScheme.secondary, size: 14),
                          ),
                      ],
                    ),
                  ),
                  ...game.players.map(
                    (p) => DataCell(
                      Text(
                        '${round.scores[p.id] ?? 0}',
                        style: TextStyle(
                          color: (round.scores[p.id] ?? 0) > 0
                              ? Colors.greenAccent
                              : Colors.white38,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Future<void> _enterRound(BuildContext context) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const RoundEntryScreen()),
    );

    if (result == true && context.mounted) {
      final game = context.read<GameProvider>().currentGame;
      if (game != null && game.isComplete) {
        await context.read<GameProvider>().finalizeGame();
        if (context.mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => WinnerScreen(game: game)),
          );
        }
      }
    }
  }

  Future<void> _confirmUndo(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Undo Last Round?'),
        content: const Text('This will remove the scores from the most recent round.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('CANCEL'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style:
                ElevatedButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.secondary),
            child: const Text('UNDO'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await context.read<GameProvider>().undoLastRound();
    }
  }

  Future<void> _confirmExit(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Leave Game?'),
        content: const Text(
            'Your game progress is saved. You can resume it from the home screen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('STAY'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('GO HOME'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      Navigator.popUntil(context, (route) => route.isFirst);
    }
  }
}

class _PlayerScoreCard extends StatelessWidget {
  final Player player;
  final int rank;
  final int targetScore;
  final Color accentColor;
  final int totalRounds;

  const _PlayerScoreCard({
    required this.player,
    required this.rank,
    required this.targetScore,
    required this.accentColor,
    required this.totalRounds,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = (player.totalScore / targetScore).clamp(0.0, 1.0);
    final isLeading = rank == 1 && player.totalScore > 0;

    Color rankColor;
    if (rank == 1) rankColor = theme.colorScheme.secondary;
    else if (rank == 2) rankColor = Colors.white60;
    else if (rank == 3) rankColor = theme.colorScheme.secondary.withValues(alpha: 0.65);
    else rankColor = Colors.white30;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: isLeading
            ? BorderSide(color: theme.colorScheme.secondary, width: 1.5)
            : BorderSide.none,
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              children: [
                // Rank badge
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: rankColor.withOpacity(0.2),
                    shape: BoxShape.circle,
                    border: Border.all(color: rankColor, width: 1.5),
                  ),
                  child: Center(
                    child: Text(
                      rank == 1
                          ? '👑'
                          : '$rank',
                      style: TextStyle(
                        color: rankColor,
                        fontWeight: FontWeight.bold,
                        fontSize: rank == 1 ? 18 : 14,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // Name
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        player.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (totalRounds > 0)
                        Text(
                          '${player.roundScores.where((s) => s > 0).length} scoring rounds',
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(color: Colors.white38),
                        ),
                    ],
                  ),
                ),

                // Total score
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${player.totalScore}',
                      style: theme.textTheme.headlineLarge?.copyWith(
                        color: isLeading ? theme.colorScheme.secondary : Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      '/ $targetScore',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: Colors.white38),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 10),

            // Progress bar
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                backgroundColor: Colors.white12,
                valueColor: AlwaysStoppedAnimation<Color>(
                  progress >= 1.0 ? Colors.redAccent : accentColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _InfoChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: Colors.white38, fontSize: 11),
        ),
      ],
    );
  }
}
