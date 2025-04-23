import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:heritage_spot/providers/favorites_provider.dart';
import 'package:heritage_spot/screens/main_screen.dart';
import 'package:provider/provider.dart';

import './providers/language_provider.dart';
import './screens/splash_screen.dart';
import './services/deep_link_manager.dart';
import './services/heritage_site_service.dart';
import './services/supabase_service.dart';
import './services/version_manager.dart';
import './theme/heritage_theme.dart';

void main() async {
  // Ensure Flutter bindings are initialized
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize environment variables
  await dotenv.load(fileName: ".env");

  // Run app immediately with splash screen, then initialize in background
  runApp(AppInitializer());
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
      // Pre-load basic data with status updates
      setState(() {
        _initializationStatus = "Checking app version...";
      });

      // Initialize Supabase early
      final supabaseService = SupabaseService();
      try {
        await supabaseService.initialize();
      } catch (e) {
        print('Supabase initialization error: $e');
        // Continue anyway as we might have cached data
      }

      // Version check and cache clearing
      if (await VersionManager.shouldClearCache()) {
        setState(() {
          _initializationStatus = "Updating cache...";
        });
        await VersionManager.clearAllCaches();
      }

      // Check for data updates from Supabase
      setState(() {
        _initializationStatus = "Checking for data updates...";
      });

      final needsUpdate = await VersionManager.checkForDataUpdates();
      if (needsUpdate) {
        setState(() {
          _initializationStatus = "New data available, updating...";
        });
      }

      // Wait for loading animation to show initial messages
      await Future.delayed(Duration(milliseconds: 500));
    } catch (e) {
      print('Error in version check: $e');
    }

    try {
      setState(() {
        _initializationStatus = "Loading data...";
      });

      print("Loading heritage site data...");
      final service = HeritageSiteService();

      // Check if we need to load site data
      bool dataLoaded = await service.isDataAlreadyLoaded();

      if (!dataLoaded) {
        setState(() {
          _initializationStatus = "Loading heritage site data...";
        });

        // Load data from Supabase
        try {
          await Future.delayed(Duration.zero, () async {
            await service.loadHeritageSiteDataFromSupabase();

            // No need to call private method here
            // Remove this line:
            // await service._loadRegionsAndStates();
          }).timeout(
            const Duration(seconds: 60),
            // Increased timeout for network operations
            onTimeout: () {
              print("Heritage site data loading timed out!");
              setState(() {
                _initializationStatus =
                    "Data loading taking longer than expected...";
              });
            },
          );
          print("Heritage site data loaded");
        } catch (e) {
          print("Data loading error: $e");
        }
      } else {
        setState(() {
          _initializationStatus = "Using cached heritage site data...";
        });
        print("Heritage site data already loaded, using cached data");
      }

      print("Data initialization complete");
    } catch (e) {
      print("Error initializing data: $e");
      setState(() {
        _initializationStatus = "Error: Unable to initialize data";
      });
    }

    // Ensure the splash screen is shown for at least 2 seconds
    await Future.delayed(Duration(seconds: 1));

    if (mounted) {
      // Complete the progress bar
      setState(() {
        _loadingProgress = 1.0;
        _initializationStatus = "Ready!";
      });

      // Short delay to show 100% completion
      await Future.delayed(Duration(milliseconds: 300));

      setState(() {
        _isInitialized = true;
      });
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
      providers: [
        ChangeNotifierProvider(create: (_) => LanguageProvider()),
        ChangeNotifierProvider(
          create: (_) => FavoritesProvider()..loadFavorites(),
        ),
      ],
      child: Consumer<LanguageProvider>(
        builder: (context, languageProvider, _) {
          return MaterialApp(
            navigatorKey: _navigatorKey,
            title: 'HeritageSpot',
            theme: HeritageTheme.lightTheme,
            home: MainScreenWithBottomNav(),
            routes: {'/main': (context) => MainScreenWithBottomNav()},
            // This ensures the language change is propagated throughout the app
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
