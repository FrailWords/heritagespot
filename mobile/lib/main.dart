import 'dart:async';

import 'package:flutter/material.dart';
import 'package:heritage_spot/screens/main_screen.dart';
import 'package:provider/provider.dart';

import './providers/language_provider.dart';
import './screens/splash_screen.dart';
import './services/database_service.dart';
import './services/deep_link_manager.dart';
import './theme/heritage_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AppInitializer());
}

class AppInitializer extends StatefulWidget {
  const AppInitializer({super.key});

  @override
  _AppInitializerState createState() => _AppInitializerState();
}

class _AppInitializerState extends State<AppInitializer> {
  bool _isInitialized = false;
  double _loadingProgress = 0.0;
  String _initializationStatus = "Initializing...";
  Timer? _progressTimer;

  @override
  void initState() {
    super.initState();
    _startLoadingAnimation();
    _initializeApp();
  }

  @override
  void dispose() {
    _progressTimer?.cancel();
    super.dispose();
  }

  void _startLoadingAnimation() {
    // Use a more realistic progress animation
    _progressTimer = Timer.periodic(Duration(milliseconds: 50), (timer) {
      if (!_isInitialized) {
        setState(() {
          // Slow down progress as it gets higher
          double increment = 0.005;
          if (_loadingProgress < 0.3) {
            increment = 0.01;
          } else if (_loadingProgress < 0.6) {
            increment = 0.007;
          }

          // Cap progress at 90% until fully initialized
          if (_loadingProgress < 0.9) {
            _loadingProgress += increment;
          }
        });
      } else {
        timer.cancel();
      }
    });
  }

  Future<void> _initializeApp() async {
    try {
      setState(() => _initializationStatus = "Preparing database...");
      // Decompress the bundled DB on first launch (no-op on subsequent launches)
      await DatabaseService().initialize();
    } catch (e) {
      print('Database initialization error: $e');
      setState(() => _initializationStatus = "Error loading database");
    }

    if (mounted) {
      setState(() {
        _loadingProgress = 1.0;
        _initializationStatus = "Ready!";
      });
      await Future.delayed(const Duration(milliseconds: 300));
      setState(() => _isInitialized = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized) {
      return MaterialApp(
        title: 'HeritageSpot',
        theme: HeritageTheme.lightTheme,
        home: SplashScreen(
          initializationStatus: _initializationStatus,
          loadingProgress: _loadingProgress,
        ),
      );
    } else {
      return MyApp();
    }
  }
}

class MyApp extends StatefulWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  _MyAppState createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final _deepLinkManager = DeepLinkManager();
  final _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    // Initialize deep links after the app is built
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initDeepLinks();
    });
  }

  Future<void> _initDeepLinks() async {
    if (_navigatorKey.currentContext != null) {
      await _deepLinkManager.initDeepLinks(_navigatorKey.currentContext!);
    }
  }

  @override
  void dispose() {
    _deepLinkManager.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [ChangeNotifierProvider(create: (_) => LanguageProvider())],
      child: Consumer<LanguageProvider>(
        builder: (context, languageProvider, _) {
          return MaterialApp(
            navigatorKey: _navigatorKey,
            title: 'HeritageSpot',
            theme: HeritageTheme.lightTheme,
            home: MainScreenWithBottomNav(),
            builder: (context, child) {
              return MediaQuery(
                // Force rebuild when language changes
                data: MediaQuery.of(context).copyWith(),
                child: child!,
              );
            },
          );
        },
      ),
    );
  }
}
