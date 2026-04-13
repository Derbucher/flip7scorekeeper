import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'models/game.dart';
import 'providers/game_provider.dart';
import 'providers/history_provider.dart';
import 'services/storage_service.dart';
import 'screens/home_screen.dart';
import 'utils/theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storageService = StorageService();
  runApp(Flip7App(storageService: storageService));
}

class Flip7App extends StatelessWidget {
  final StorageService storageService;

  const Flip7App({super.key, required this.storageService});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => GameProvider(storageService)..init(),
        ),
        ChangeNotifierProvider(
          create: (_) => HistoryProvider(storageService)..init(),
        ),
      ],
      child: const _AppRoot(),
    );
  }
}

class _AppRoot extends StatelessWidget {
  const _AppRoot();

  @override
  Widget build(BuildContext context) {
    // Watch only the activeVersion so we rebuild only on version changes.
    final version = context.select<GameProvider, GameVersion>(
      (p) => p.activeVersion,
    );
    final theme = version == GameVersion.vengeance
        ? AppTheme.vengeanceTheme
        : AppTheme.flip7Theme;

    return MaterialApp(
      title: 'Flip 7 Scorekeeper',
      debugShowCheckedModeBanner: false,
      theme: theme,
      home: const _SplashWrapper(),
    );
  }
}

/// Shows a brief loading state while providers initialize,
/// then hands off to HomeScreen.
class _SplashWrapper extends StatefulWidget {
  const _SplashWrapper();

  @override
  State<_SplashWrapper> createState() => _SplashWrapperState();
}

class _SplashWrapperState extends State<_SplashWrapper> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    // Wait one frame for providers to finish their async init
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(milliseconds: 400), () {
        if (mounted) setState(() => _ready = true);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return _buildSplash(context);
    }
    return const HomeScreen();
  }

  Widget _buildSplash(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _splashCard('7', Colors.red.shade600, -0.15),
                _splashCard('7', Colors.blue.shade600, 0),
                _splashCard('7', Colors.green.shade600, 0.15),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              'FLIP 7',
              style: theme.textTheme.displayLarge?.copyWith(
                color: theme.colorScheme.secondary,
                fontSize: 52,
                fontWeight: FontWeight.w900,
                letterSpacing: 6,
              ),
            ),
            const SizedBox(height: 24),
            const CircularProgressIndicator(strokeWidth: 2),
          ],
        ),
      ),
    );
  }

  Widget _splashCard(String value, Color color, double rotation) {
    return Transform.rotate(
      angle: rotation,
      child: Container(
        width: 56,
        height: 78,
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
              fontSize: 32,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ),
    );
  }
}
