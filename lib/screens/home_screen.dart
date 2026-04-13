import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/game_provider.dart';
import '../providers/history_provider.dart';
import '../models/game.dart';
import '../utils/theme.dart';
import 'setup_screen.dart';
import 'scoring_screen.dart';
import 'history_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final gameProvider = context.watch<GameProvider>();

    return Scaffold(
      body: Container(
        // Split gradient: blue on the left, dark red on the right
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              AppTheme.f7Bg,
              Color(0xFF150010),
              AppTheme.wvBg,
            ],
            stops: [0.0, 0.5, 1.0],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Logo / Title
                  _buildLogo(context),
                  const SizedBox(height: 60),

                  // Resume game card (shown when active game exists)
                  if (gameProvider.hasActiveGame) ...[
                    _buildResumeCard(context, gameProvider),
                    const SizedBox(height: 16),
                  ],

                  // New Game button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _handleNewGame(context, gameProvider),
                      icon: const Icon(Icons.add_circle_outline, size: 24),
                      label: const Text('NEW GAME'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1565C0),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        textStyle: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Game History button
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _openHistory(context),
                      icon: const Icon(Icons.history, size: 24),
                      label: const Text('GAME HISTORY'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white70,
                        side: const BorderSide(color: Colors.white38, width: 2),
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        textStyle: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogo(BuildContext context) {
    return Column(
      children: [
        // Split card cluster — left card blue, right card red, middle amber
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildCardIcon('7', Colors.blue.shade700, -0.15),
            _buildCardIcon('7', Colors.green.shade600, 0),
            _buildCardIcon('7', Colors.red.shade700, 0.15),
          ],
        ),
        const SizedBox(height: 20),
        ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            colors: [Color(0xFF5599FF), Colors.white, Color(0xFFFF6633)],
            stops: [0.0, 0.5, 1.0],
          ).createShader(bounds),
          child: const Text(
            'FLIP 7',
            style: TextStyle(
              color: Colors.white,
              fontSize: 56,
              fontWeight: FontWeight.w900,
              letterSpacing: 6,
            ),
          ),
        ),
        const Text(
          'SCORE TRACKER',
          style: TextStyle(
            color: Colors.white54,
            fontSize: 16,
            letterSpacing: 4,
          ),
        ),
      ],
    );
  }

  Widget _buildCardIcon(String value, Color color, double rotation) {
    return Transform.rotate(
      angle: rotation,
      child: Container(
        width: 64,
        height: 90,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.5),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 36,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildResumeCard(BuildContext context, GameProvider gameProvider) {
    final game = gameProvider.currentGame!;
    final versionLabel = game.version == GameVersion.flip7
        ? 'Flip 7'
        : 'With a Vengeance';
    final playerNames = game.players.map((p) => p.name).join(', ');
    final roundNum = game.rounds.length;
    final accentColor = game.version == GameVersion.flip7
        ? AppTheme.f7Primary
        : AppTheme.wvPrimary;

    return Card(
      color: accentColor.withValues(alpha: 0.25),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: accentColor, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.play_circle_fill, color: Colors.greenAccent, size: 20),
                SizedBox(width: 8),
                Text(
                  'GAME IN PROGRESS',
                  style: TextStyle(
                    color: Colors.greenAccent,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(versionLabel,
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16)),
            Text(playerNames,
                style: const TextStyle(color: Colors.white70, fontSize: 14),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
            Text('Round $roundNum completed',
                style: const TextStyle(color: Colors.white38, fontSize: 14)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _resumeGame(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.greenAccent.shade700,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text('RESUME'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _confirmDiscard(context, gameProvider),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.redAccent,
                      side: const BorderSide(color: Colors.redAccent),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text('DISCARD'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleNewGame(
      BuildContext context, GameProvider gameProvider) async {
    if (gameProvider.hasActiveGame) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Start New Game?'),
          content: const Text(
              'You have a game in progress. Starting a new game will discard it.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('CANCEL'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style:
                  ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
              child: const Text('DISCARD & START NEW'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
      await gameProvider.discardActiveGame();
    }

    if (!context.mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SetupScreen()),
    );
  }

  void _resumeGame(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ScoringScreen()),
    );
  }

  Future<void> _confirmDiscard(
      BuildContext context, GameProvider gameProvider) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Discard Game?'),
        content: const Text(
            'This will permanently delete the current game in progress.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('CANCEL'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text('DISCARD'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await gameProvider.discardActiveGame();
    }
  }

  void _openHistory(BuildContext context) {
    context.read<HistoryProvider>().refresh();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const HistoryScreen()),
    );
  }
}
