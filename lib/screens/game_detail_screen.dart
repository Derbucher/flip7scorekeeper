import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/game.dart';
import '../models/player.dart';

class GameDetailScreen extends StatelessWidget {
  final Game game;

  const GameDetailScreen({super.key, required this.game});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isVengeance = game.version == GameVersion.vengeance;
    final accentColor =
        isVengeance ? Colors.red.shade700 : theme.colorScheme.primary;
    final dateStr =
        DateFormat('MMMM d, y  h:mm a').format(game.createdAt);
    final winnerNames = game.winners.map((w) => w.name).join(' & ');

    // Sorted by final score
    final sortedPlayers = List<Player>.from(game.players)
      ..sort((a, b) => b.totalScore.compareTo(a.totalScore));

    return Scaffold(
      appBar: AppBar(
        backgroundColor: accentColor,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(isVengeance ? 'FLIP 7: VENGEANCE' : 'FLIP 7'),
            Text(dateStr,
                style: const TextStyle(fontSize: 12, color: Colors.white70)),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Winner banner
            if (winnerNames.isNotEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.secondary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: theme.colorScheme.secondary, width: 1.5),
                ),
                child: Row(
                  children: [
                    const Text('🏆', style: TextStyle(fontSize: 28)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'WINNER',
                            style: TextStyle(
                              fontSize: 11,
                              color: theme.colorScheme.secondary,
                              letterSpacing: 2,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            winnerNames,
                            style: theme.textTheme.headlineMedium
                                ?.copyWith(color: theme.colorScheme.secondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

            // Game meta
            _buildMetaRow(context, game),
            const SizedBox(height: 20),

            // Round-by-round table
            _buildSectionLabel(context, 'ROUND BY ROUND'),
            const SizedBox(height: 8),
            _buildRoundTable(context, game, sortedPlayers, accentColor),
            const SizedBox(height: 20),

            // Final totals
            _buildSectionLabel(context, 'FINAL STANDINGS'),
            const SizedBox(height: 8),
            ...sortedPlayers.asMap().entries.map((entry) {
              final rank = entry.key + 1;
              final player = entry.value;
              final isWinner =
                  game.winners.any((w) => w.id == player.id);
              return _FinalStandingRow(
                rank: rank,
                player: player,
                isWinner: isWinner,
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionLabel(BuildContext context, String label) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 11,
        color: Colors.white38,
        letterSpacing: 2.5,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildMetaRow(BuildContext context, Game game) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _MetaChip(
          icon: Icons.repeat_rounded,
          label: '${game.rounds.length} Rounds',
        ),
        _MetaChip(
          icon: Icons.group_rounded,
          label: '${game.players.length} Players',
        ),
        _MetaChip(
          icon: Icons.flag_rounded,
          label: 'Target: ${game.targetScore}',
        ),
      ],
    );
  }

  Widget _buildRoundTable(BuildContext context, Game game,
      List<Player> sortedPlayers, Color accentColor) {
    if (game.rounds.isEmpty) {
      return const Center(
        child: Text('No rounds played',
            style: TextStyle(color: Colors.white38)),
      );
    }

    return Card(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(Colors.white10),
          columns: [
            const DataColumn(
              label: Text('Round',
                  style: TextStyle(
                      color: Colors.white54, fontWeight: FontWeight.bold)),
            ),
            ...sortedPlayers.map(
              (p) => DataColumn(
                label: Text(
                  p.name,
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const DataColumn(
              label: Text(''),
            ),
          ],
          rows: [
            // Round rows
            ...game.rounds.map((round) {
              return DataRow(
                color: round.isFinaleRound
                    ? WidgetStateProperty.all(
                        Theme.of(context).colorScheme.secondary.withValues(alpha: 0.12))
                    : null,
                cells: [
                  DataCell(Row(children: [
                    Text(
                      '${round.roundNumber}',
                      style: const TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.bold),
                    ),
                    if (round.isFinaleRound)
                      Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child: Icon(Icons.star_rounded,
                            color: Theme.of(context).colorScheme.secondary, size: 14),
                      ),
                  ])),
                  ...sortedPlayers.map(
                    (p) => DataCell(
                      Text(
                        '${round.scores[p.id] ?? 0}',
                        style: TextStyle(
                          color: (round.scores[p.id] ?? 0) > 0
                              ? Colors.greenAccent
                              : Colors.white24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const DataCell(Text('')),
                ],
              );
            }),
            // Totals row
            DataRow(
              color: WidgetStateProperty.all(Colors.white10),
              cells: [
                const DataCell(
                  Text('TOTAL',
                      style: TextStyle(
                          color: Colors.white54,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          letterSpacing: 1)),
                ),
                ...sortedPlayers.map(
                  (p) => DataCell(
                    Text(
                      '${p.totalScore}',
                       style: TextStyle(
                        color:
                            game.winners.any((w) => w.id == p.id)
                                ? Theme.of(context).colorScheme.secondary
                                : Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
                const DataCell(Text('')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FinalStandingRow extends StatelessWidget {
  final int rank;
  final Player player;
  final bool isWinner;

  const _FinalStandingRow({
    required this.rank,
    required this.player,
    required this.isWinner,
  });

  @override
  Widget build(BuildContext context) {
    final secondary = Theme.of(context).colorScheme.secondary;
    Color rankColor;
    if (rank == 1) rankColor = secondary;
    else if (rank == 2) rankColor = Colors.white60;
    else if (rank == 3) rankColor = secondary.withValues(alpha: 0.65);
    else rankColor = Colors.white24;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isWinner
            ? secondary.withValues(alpha: 0.1)
            : Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isWinner ? secondary : Colors.white12,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Text(
              '$rank',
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
              style: TextStyle(
                color: isWinner ? Colors.white : Colors.white70,
                fontWeight:
                    isWinner ? FontWeight.bold : FontWeight.normal,
                fontSize: 16,
              ),
            ),
          ),
          Text(
            '${player.totalScore} pts',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: isWinner ? secondary : Colors.white54,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MetaChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.white38),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
