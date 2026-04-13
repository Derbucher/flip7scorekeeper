import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/game.dart';
import '../models/player.dart';
import '../providers/game_provider.dart';
import '../services/scoring_engine.dart';
import '../utils/theme.dart';

class RoundEntryScreen extends StatefulWidget {
  const RoundEntryScreen({super.key});

  @override
  State<RoundEntryScreen> createState() => _RoundEntryScreenState();
}

class _RoundEntryScreenState extends State<RoundEntryScreen> {
  // Maps playerId -> current score input (null = not entered / busted)
  final Map<String, RoundScoreInput?> _inputs = {};
  // Track which player panels are expanded
  final Map<String, bool> _expanded = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final game = context.read<GameProvider>().currentGame;
      if (game != null) {
        for (final p in game.players) {
          _inputs[p.id] = null;
          _expanded[p.id] = false;
        }
        setState(() {});
      }
    });
  }

  bool _hasEntry(String playerId) => _inputs[playerId] != null;

  int get _enteredCount =>
      _inputs.values.where((v) => v != null).length;

  Future<void> _endRound() async {
    final provider = context.read<GameProvider>();
    final isFinale = await provider.submitRound(_inputs);
    if (mounted) Navigator.pop(context, isFinale);
  }

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameProvider>().currentGame;
    if (game == null) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final isVengeance = game.version == GameVersion.vengeance;
    final appBarColor = theme.colorScheme.primary;
    final totalPlayers = game.players.length;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: appBarColor,
        title: Text('ROUND ${game.currentRoundNumber}'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Text(
                '$_enteredCount / $totalPlayers',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white70,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Hint banner
          Container(
            width: double.infinity,
            color: Colors.white10,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
            child: Text(
              'Enter scores in any order. Blank players will score 0.',
              style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white54),
            ),
          ),

          // Player list
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: game.players.length,
              itemBuilder: (ctx, i) {
                final player = game.players[i];
                return _PlayerEntryCard(
                  player: player,
                  version: game.version,
                  input: _inputs[player.id],
                  isExpanded: _expanded[player.id] ?? false,
                  accentColor: appBarColor,
                  onToggleExpand: () {
                    setState(() {
                      _expanded[player.id] = !(_expanded[player.id] ?? false);
                    });
                  },
                  onInputChanged: (input) {
                    setState(() => _inputs[player.id] = input);
                  },
                  onClear: () {
                    setState(() {
                      _inputs[player.id] = null;
                      _expanded[player.id] = false;
                    });
                  },
                );
              },
            ),
          ),

          // End Round button
          _buildEndRoundBar(context, game, appBarColor),
        ],
      ),
    );
  }

  Widget _buildEndRoundBar(
      BuildContext context, Game game, Color accentColor) {
    final theme = Theme.of(context);
    final notEntered = game.players
        .where((p) => !_hasEntry(p.id))
        .map((p) => p.name)
        .toList();

    return SafeArea(
      top: false,
      left: false,
      right: false,
      child: Container(
        decoration: BoxDecoration(
          color: theme.cardTheme.color ?? theme.colorScheme.surface,
          boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 8)],
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (notEntered.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  '${notEntered.join(', ')} will score 0',
                  style: const TextStyle(
                    color: Colors.white38,
                    fontSize: 13,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _endRound,
                icon: const Icon(Icons.check_circle_rounded, size: 24),
                label: const Text('END ROUND'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.greenAccent.shade700,
                  padding: const EdgeInsets.symmetric(vertical: 16),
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
    );
  }
}

// ── Per-player entry card ────────────────────────────────────────────────────

class _PlayerEntryCard extends StatefulWidget {
  final Player player;
  final GameVersion version;
  final RoundScoreInput? input;
  final bool isExpanded;
  final Color accentColor;
  final VoidCallback onToggleExpand;
  final ValueChanged<RoundScoreInput?> onInputChanged;
  final VoidCallback onClear;

  const _PlayerEntryCard({
    required this.player,
    required this.version,
    required this.input,
    required this.isExpanded,
    required this.accentColor,
    required this.onToggleExpand,
    required this.onInputChanged,
    required this.onClear,
  });

  @override
  State<_PlayerEntryCard> createState() => _PlayerEntryCardState();
}

class _PlayerEntryCardState extends State<_PlayerEntryCard> {
  late Set<int> _selectedCards;
  late bool _hasX2;
  late bool _hasLucky13;
  late bool _hasDivide2;
  late Set<int> _selectedBonus;    // Base: values 2/4/6/8/10
  late Set<int> _selectedPenalty;  // Vengeance: values 2/4/6/8/10

  @override
  void initState() {
    super.initState();
    _resetFromInput(widget.input);
  }

  @override
  void didUpdateWidget(_PlayerEntryCard old) {
    super.didUpdateWidget(old);
    if (old.input != widget.input && widget.input == null) {
      _resetFromInput(null);
    }
  }

  void _resetFromInput(RoundScoreInput? input) {
    if (input == null) {
      _selectedCards = {};
      _hasX2 = false;
      _hasLucky13 = false;
      _hasDivide2 = false;
      _selectedBonus = {};
      _selectedPenalty = {};
    } else {
      _selectedCards = Set<int>.from(input.numberCards);
      _hasX2 = input.hasX2;
      _hasLucky13 = input.hasLucky13;
      _hasDivide2 = input.hasDivide2;
      _selectedBonus = Set<int>.from(input.bonusCards);
      _selectedPenalty = Set<int>.from(input.penaltyCards);
    }
  }

  void _notify() {
    if (_selectedCards.isEmpty && !_hasLucky13) {
      widget.onInputChanged(null);
      return;
    }
    widget.onInputChanged(RoundScoreInput(
      numberCards: _selectedCards.toList(),
      hasX2: _hasX2,
      hasLucky13: _hasLucky13,
      hasDivide2: _hasDivide2,
      bonusCards: _selectedBonus.toList(),
      penaltyCards: _selectedPenalty.toList(),
    ));
  }

  int get _cardCount => _selectedCards.length + (_hasLucky13 ? 1 : 0);

  int get _previewScore {
    final input = widget.input;
    if (input == null) return 0;
    return ScoringEngine.calculate(input, widget.version);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasEntry = widget.input != null;
    final isVengeance = widget.version == GameVersion.vengeance;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: hasEntry
            ? BorderSide(color: widget.accentColor, width: 1.5)
            : const BorderSide(color: Colors.white12),
      ),
      child: Column(
        children: [
          // Header row
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: widget.onToggleExpand,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  // Status indicator
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: hasEntry
                          ? Colors.greenAccent
                          : Colors.white24,
                    ),
                  ),
                  const SizedBox(width: 12),

                  Expanded(
                    child: Text(
                      widget.player.name,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),

                  // Card count
                  if (_cardCount > 0)
                    Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: _cardCount == 7
                            ? Theme.of(context).colorScheme.secondary.withValues(alpha: 0.3)
                            : widget.accentColor.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: _cardCount == 7
                              ? Theme.of(context).colorScheme.secondary
                              : widget.accentColor,
                        ),
                      ),
                      child: Text(
                        '$_cardCount cards${_cardCount == 7 ? ' +15!' : ''}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: _cardCount == 7
                              ? Theme.of(context).colorScheme.secondary
                              : Colors.white,
                        ),
                      ),
                    ),

                  // Score preview
                  Text(
                    hasEntry ? '$_previewScore pts' : '—',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: hasEntry ? Colors.white : Colors.white24,
                      fontSize: 22,
                    ),
                  ),

                  const SizedBox(width: 8),
                  Icon(
                    widget.isExpanded
                        ? Icons.expand_less
                        : Icons.expand_more,
                    color: Colors.white54,
                  ),
                ],
              ),
            ),
          ),

          // Expanded card selector
          if (widget.isExpanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Divider(height: 1),
                  const SizedBox(height: 12),

                  // Number cards
                  _buildLabel(context, 'NUMBER CARDS'),
                  const SizedBox(height: 8),
                  _buildNumberCards(context),
                  const SizedBox(height: 12),

                  // Vengeance: Lucky 13 toggle
                  if (isVengeance && _selectedCards.contains(13)) ...[
                    _buildLabel(context, 'LUCKY 13'),
                    const SizedBox(height: 4),
                    SwitchListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Second 13 (Lucky 13)',
                          style: TextStyle(fontSize: 14)),
                      subtitle: const Text('Hold two 13s in your hand',
                          style: TextStyle(fontSize: 12, color: Colors.white38)),
                      value: _hasLucky13,
                      activeColor: Theme.of(context).colorScheme.secondary,
                      onChanged: (v) {
                        setState(() => _hasLucky13 = v);
                        _notify();
                      },
                    ),
                    const SizedBox(height: 8),
                  ],

                  // Base: x2 modifier
                  if (!isVengeance) ...[
                    _buildLabel(context, 'MULTIPLIER'),
                    const SizedBox(height: 4),
                    _buildX2Toggle(context),
                    const SizedBox(height: 12),
                  ],

                  // Vengeance: /2 modifier
                  if (isVengeance) ...[
                    _buildLabel(context, 'DIVIDER'),
                    const SizedBox(height: 4),
                    _buildDivide2Toggle(context),
                    const SizedBox(height: 12),
                  ],

                  // Base: bonus cards
                  if (!isVengeance) ...[
                    _buildLabel(context, 'BONUS CARDS'),
                    const SizedBox(height: 8),
                    _buildModifierChips(
                      context,
                      values: ScoringEngine.baseBonusValues,
                      selected: _selectedBonus,
                      color: Colors.greenAccent,
                      prefix: '+',
                      onToggle: (v) {
                        setState(() {
                          if (_selectedBonus.contains(v)) {
                            _selectedBonus.remove(v);
                          } else {
                            _selectedBonus.add(v);
                          }
                        });
                        _notify();
                      },
                    ),
                    const SizedBox(height: 12),
                  ],

                  // Vengeance: penalty cards
                  if (isVengeance) ...[
                    _buildLabel(context, 'PENALTY CARDS'),
                    const SizedBox(height: 8),
                    _buildModifierChips(
                      context,
                      values: ScoringEngine.vengeancePenaltyValues,
                      selected: _selectedPenalty,
                      color: Colors.redAccent,
                      prefix: '-',
                      onToggle: (v) {
                        setState(() {
                          if (_selectedPenalty.contains(v)) {
                            _selectedPenalty.remove(v);
                          } else {
                            _selectedPenalty.add(v);
                          }
                        });
                        _notify();
                      },
                    ),
                    const SizedBox(height: 12),
                  ],

                  // Zero card warning (Vengeance)
                  if (isVengeance &&
                      _selectedCards.contains(0) &&
                      _cardCount < 7)
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.redAccent),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.warning_amber_rounded,
                              color: Colors.redAccent, size: 18),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Holding a 0 with fewer than 7 cards = score of 0',
                              style: TextStyle(
                                  color: Colors.redAccent, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: 8),

                  // Clear button
                  if (hasEntry)
                    TextButton.icon(
                      onPressed: () {
                        setState(() => _resetFromInput(null));
                        widget.onClear();
                      },
                      icon: const Icon(Icons.clear_rounded,
                          color: Colors.redAccent, size: 18),
                      label: const Text('CLEAR ENTRY',
                          style: TextStyle(color: Colors.redAccent)),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLabel(BuildContext context, String label) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 11,
        color: Colors.white38,
        letterSpacing: 2,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildNumberCards(BuildContext context) {
    final maxCard = widget.version == GameVersion.flip7 ? 12 : 13;
    final values = List.generate(maxCard + 1, (i) => i);

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: values.map((v) {
        final isSelected = _selectedCards.contains(v);
        final color = AppTheme.cardChipColor(v, isSelected);

        return GestureDetector(
          onTap: () {
            setState(() {
              if (isSelected) {
                _selectedCards.remove(v);
                // If we unselect 13, also remove lucky13
                if (v == 13) _hasLucky13 = false;
              } else {
                _selectedCards.add(v);
              }
            });
            _notify();
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 46,
            height: 60,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isSelected ? Colors.white : Colors.white24,
                width: isSelected ? 2 : 1,
              ),
              boxShadow: isSelected
                  ? [BoxShadow(color: color.withValues(alpha: 0.5), blurRadius: 6)]
                  : [],
            ),
            child: Center(
              child: Text(
                '$v',
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.white38,
                  fontWeight: FontWeight.bold,
                  fontSize: v >= 10 ? 16 : 20,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildX2Toggle(BuildContext context) {
    return GestureDetector(
      onTap: () {
        setState(() => _hasX2 = !_hasX2);
        _notify();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: _hasX2
              ? Colors.purple.withValues(alpha: 0.4)
              : Colors.white10,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _hasX2 ? Colors.purple : Colors.white24,
            width: _hasX2 ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.close_rounded,
                color: _hasX2 ? Colors.purple : Colors.white38, size: 16),
            const SizedBox(width: 4),
            Text(
              'x2 Multiplier',
              style: TextStyle(
                color: _hasX2 ? Colors.white : Colors.white38,
                fontWeight: _hasX2 ? FontWeight.bold : FontWeight.normal,
              ),
            ),
            if (_hasX2) ...[
              const SizedBox(width: 8),
              const Icon(Icons.check_circle, color: Colors.purple, size: 16),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDivide2Toggle(BuildContext context) {
    return GestureDetector(
      onTap: () {
        setState(() => _hasDivide2 = !_hasDivide2);
        _notify();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: _hasDivide2
              ? Colors.deepOrange.withValues(alpha: 0.4)
              : Colors.white10,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _hasDivide2 ? Colors.deepOrange : Colors.white24,
            width: _hasDivide2 ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '÷2 Divider',
              style: TextStyle(
                color: _hasDivide2 ? Colors.white : Colors.white38,
                fontWeight:
                    _hasDivide2 ? FontWeight.bold : FontWeight.normal,
              ),
            ),
            if (_hasDivide2) ...[
              const SizedBox(width: 8),
              const Icon(Icons.check_circle,
                  color: Colors.deepOrange, size: 16),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildModifierChips(
    BuildContext context, {
    required List<int> values,
    required Set<int> selected,
    required Color color,
    required String prefix,
    required ValueChanged<int> onToggle,
  }) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: values.map((v) {
        final isSelected = selected.contains(v);
        return GestureDetector(
          onTap: () => onToggle(v),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected
                  ? color.withValues(alpha: 0.3)
                  : Colors.white10,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isSelected ? color : Colors.white24,
                width: isSelected ? 2 : 1,
              ),
            ),
            child: Text(
              '$prefix$v',
              style: TextStyle(
                color: isSelected ? color : Colors.white38,
                fontWeight:
                    isSelected ? FontWeight.bold : FontWeight.normal,
                fontSize: 15,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
