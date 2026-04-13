import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/game.dart';
import '../providers/history_provider.dart';
import 'game_detail_screen.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final historyProvider = context.watch<HistoryProvider>();
    final history = historyProvider.history;
    return Scaffold(
      appBar: AppBar(
        title: const Text('GAME HISTORY'),
        actions: [
          if (history.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_rounded),
              tooltip: 'Clear All History',
              onPressed: () => _confirmClearAll(context, historyProvider),
            ),
        ],
      ),
      body: historyProvider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : history.isEmpty
              ? _buildEmpty(context)
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: history.length,
                  itemBuilder: (ctx, i) {
                    final game = history[i];
                    return _HistoryCard(
                      game: game,
                      onTap: () => _openDetail(context, game),
                      onDelete: () => historyProvider.deleteGame(game.id),
                    );
                  },
                ),
    );
  }

  Widget _buildEmpty(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.history_rounded, size: 72, color: Colors.white24),
          const SizedBox(height: 16),
          Text(
            'No games played yet',
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(color: Colors.white38),
          ),
          const SizedBox(height: 8),
          Text(
            'Completed games will appear here',
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: Colors.white24),
          ),
        ],
      ),
    );
  }

  void _openDetail(BuildContext context, Game game) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => GameDetailScreen(game: game)),
    );
  }

  Future<void> _confirmClearAll(
      BuildContext context, HistoryProvider provider) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear All History?'),
        content:
            const Text('This will permanently delete all saved game records.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('CANCEL'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style:
                ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text('CLEAR ALL'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      for (final game in List.from(provider.history)) {
        await provider.deleteGame(game.id);
      }
    }
  }
}

class _HistoryCard extends StatelessWidget {
  final Game game;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _HistoryCard({
    required this.game,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isVengeance = game.version == GameVersion.vengeance;
    final accentColor =
        isVengeance ? Colors.red.shade700 : theme.colorScheme.primary;
    final dateStr = DateFormat('MMM d, y  h:mm a').format(game.createdAt);
    final winnerNames = game.winners.map((w) => w.name).join(' & ');
    final versionLabel = isVengeance ? 'Vengeance' : 'Flip 7';

    return Dismissible(
      key: Key(game.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: Colors.redAccent.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete_rounded, color: Colors.redAccent),
      ),
      confirmDismiss: (_) async {
        return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Delete Game?'),
            content: const Text('This game record will be permanently deleted.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('CANCEL'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.redAccent),
                child: const Text('DELETE'),
              ),
            ],
          ),
        );
      },
      onDismissed: (_) => onDelete(),
      child: Card(
        margin: const EdgeInsets.only(bottom: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: accentColor.withValues(alpha: 0.4)),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Version badge
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: accentColor, width: 1.5),
                  ),
                  child: Center(
                    child: Text(
                      isVengeance ? '⚡' : '7',
                      style: TextStyle(
                        fontSize: isVengeance ? 24 : 28,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            versionLabel,
                            style: TextStyle(
                              fontSize: 12,
                              color: accentColor,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${game.rounds.length} rounds  •  ${game.players.length} players',
                            style: theme.textTheme.bodyMedium
                                ?.copyWith(color: Colors.white38),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      if (winnerNames.isNotEmpty)
                        Row(
                          children: [
                            const Text('🏆 ',
                                style: TextStyle(fontSize: 14)),
                            Expanded(
                              child: Text(
                                winnerNames,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: theme.colorScheme.secondary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      const SizedBox(height: 4),
                      Text(
                        dateStr,
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: Colors.white24, fontSize: 12),
                      ),
                    ],
                  ),
                ),

                const Icon(Icons.chevron_right_rounded, color: Colors.white38),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
