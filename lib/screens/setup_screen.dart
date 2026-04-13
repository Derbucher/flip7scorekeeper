import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/game.dart';
import '../providers/game_provider.dart';
import '../providers/history_provider.dart';
import '../utils/theme.dart';
import 'scoring_screen.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  GameVersion _selectedVersion = GameVersion.flip7;
  final List<String> _players = [];
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _targetController =
      TextEditingController(text: '200');
  final FocusNode _nameFocus = FocusNode();
  List<String> _filteredSuggestions = [];
  List<String> _savedNames = [];
  bool _showSuggestions = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final names = context.read<HistoryProvider>().savedNames;
      setState(() => _savedNames = names);
    });

    _nameController.addListener(() {
      final query = _nameController.text.trim().toLowerCase();
      setState(() {
        if (query.isEmpty) {
          _filteredSuggestions = [];
          _showSuggestions = false;
        } else {
          _filteredSuggestions = _savedNames
              .where((n) =>
                  n.toLowerCase().contains(query) && !_players.contains(n))
              .toList();
          _showSuggestions = _filteredSuggestions.isNotEmpty;
        }
      });
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _targetController.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  void _addPlayer(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    if (_players.contains(trimmed)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$trimmed is already in the game')),
      );
      return;
    }
    setState(() {
      _players.add(trimmed);
      _nameController.clear();
      _showSuggestions = false;
    });
  }

  void _removePlayer(int index) {
    setState(() => _players.removeAt(index));
  }

  Future<void> _startGame() async {
    final targetText = _targetController.text.trim();
    final target = int.tryParse(targetText);
    if (target == null || target < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid target score (minimum 10)')),
      );
      return;
    }

    await context.read<GameProvider>().startGame(
          version: _selectedVersion,
          playerNames: _players,
          targetScore: target,
        );

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const ScoringScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accentColor = theme.colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: const Text('NEW GAME'),
        backgroundColor: accentColor,
        leading: const BackButton(),
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Version selector
              _buildSectionLabel(context, 'GAME VERSION'),
              const SizedBox(height: 10),
              _buildVersionSelector(context, accentColor),
              const SizedBox(height: 24),

              // Target score
              _buildSectionLabel(context, 'TARGET SCORE'),
              const SizedBox(height: 10),
              _buildTargetScoreField(context),
              const SizedBox(height: 24),

              // Player name entry
              _buildSectionLabel(context, 'ADD PLAYERS'),
              const SizedBox(height: 10),
              _buildNameEntry(context, accentColor),
              const SizedBox(height: 12),

              // Player list
              if (_players.isNotEmpty) ...[
                _buildPlayerList(context, accentColor),
                const SizedBox(height: 24),
              ],

              // Start game
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _players.length >= 2 ? _startGame : null,
                  icon: const Icon(Icons.play_arrow_rounded, size: 28),
                  label: const Text('START GAME'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentColor,
                    disabledBackgroundColor: Colors.white12,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    textStyle: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                    ),
                  ),
                ),
              ),
              if (_players.length < 2)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Center(
                    child: Text(
                      'Add at least 2 players to start',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: Colors.white38),
                    ),
                  ),
                ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionLabel(BuildContext context, String label) {
    return Text(
      label,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: Colors.white54,
            letterSpacing: 2,
            fontSize: 12,
          ),
    );
  }

  Widget _buildVersionSelector(BuildContext context, Color accentColor) {
    final flip7Color = AppTheme.f7Primary;
    final vengeanceColor = AppTheme.wvPrimary;
    return Row(
      children: [
        Expanded(
          child: _VersionCard(
            title: 'Flip 7',
            subtitle: 'Classic',
            color: flip7Color,
            isSelected: _selectedVersion == GameVersion.flip7,
            onTap: () {
              setState(() => _selectedVersion = GameVersion.flip7);
              context.read<GameProvider>().setActiveVersion(GameVersion.flip7);
            },
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _VersionCard(
            title: 'Vengeance',
            subtitle: 'With a Vengeance',
            color: vengeanceColor,
            isSelected: _selectedVersion == GameVersion.vengeance,
            onTap: () {
              setState(() => _selectedVersion = GameVersion.vengeance);
              context.read<GameProvider>().setActiveVersion(GameVersion.vengeance);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTargetScoreField(BuildContext context) {
    return TextField(
      controller: _targetController,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: const InputDecoration(
        labelText: 'Target Score',
        prefixIcon: Icon(Icons.flag_rounded),
        suffixText: 'pts',
        helperText: 'Game ends when a player reaches this score',
        helperStyle: TextStyle(color: Colors.white38),
      ),
      onChanged: (_) {},
    );
  }

  Widget _buildNameEntry(BuildContext context, Color accentColor) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _nameController,
                focusNode: _nameFocus,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Player Name',
                  prefixIcon: Icon(Icons.person_add_rounded),
                  hintText: 'Enter name and tap Add',
                ),
                onSubmitted: _addPlayer,
              ),
            ),
            const SizedBox(width: 12),
            ElevatedButton(
              onPressed: () => _addPlayer(_nameController.text),
              style: ElevatedButton.styleFrom(
                backgroundColor: accentColor,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
              ),
              child: const Text('ADD'),
            ),
          ],
        ),

        // Autocomplete suggestions
        if (_showSuggestions)
          Container(
            margin: const EdgeInsets.only(top: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF0F3460),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.white24),
            ),
            child: ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _filteredSuggestions.length,
              itemBuilder: (ctx, i) {
                final name = _filteredSuggestions[i];
                return ListTile(
                  dense: true,
                  leading: const Icon(Icons.history, size: 16, color: Colors.white54),
                  title: Text(name),
                  onTap: () => _addPlayer(name),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildPlayerList(BuildContext context, Color accentColor) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${_players.length} PLAYER${_players.length > 1 ? 'S' : ''} ADDED',
          style: theme.textTheme.labelLarge?.copyWith(
            color: Colors.white54,
            letterSpacing: 2,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 8),
        ...List.generate(_players.length, (i) {
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: accentColor.withOpacity(0.7),
                child: Text(
                  '${i + 1}',
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
              title: Text(_players[i],
                  style: theme.textTheme.titleMedium),
              trailing: IconButton(
                icon: const Icon(Icons.close, color: Colors.redAccent),
                onPressed: () => _removePlayer(i),
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _VersionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _VersionCard({
    required this.title,
    required this.subtitle,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.4) : Colors.white10,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? color : Colors.white24,
            width: isSelected ? 2.5 : 1,
          ),
          boxShadow: isSelected
              ? [BoxShadow(color: color.withOpacity(0.4), blurRadius: 12)]
              : [],
        ),
        child: Column(
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: isSelected ? Colors.white : Colors.white54,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                color: isSelected ? Colors.white70 : Colors.white38,
              ),
            ),
            if (isSelected) ...[
              const SizedBox(height: 8),
              Icon(Icons.check_circle, color: color, size: 20),
            ],
          ],
        ),
      ),
    );
  }
}
