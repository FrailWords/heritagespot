import 'dart:async';
import 'package:flutter/material.dart';
import 'package:heritage_spot/theme/heritage_theme.dart';
import 'package:provider/provider.dart';

import './providers/language_provider.dart';
import './screens/main_screen.dart';
import './screens/splash_screen.dart';
import './services/deep_link_manager.dart';
import './services/heritage_site_service.dart';
import './services/version_manager.dart';

void main() async {
  // Ensure Flutter bindings are initialized
  WidgetsFlutterBinding.ensureInitialized();

  // Run app immediately with splash screen, then initialize in background
  runApp(AppInitializer());
}

class AppInitializer extends StatefulWidget {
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

  // In _initializeApp method of _AppInitializerState class
  Future<void> _initializeApp() async {
    try {
      // Pre-load basic data with status updates
      setState(() {
        _initializationStatus = "Checking app version...";
      });

      // Version check and cache clearing
      if (await VersionManager.shouldClearCache()) {
        setState(() {
          _initializationStatus = "Updating cache...";
        });
        await VersionManager.clearAllCaches();
      }

      // Wait for loading animation to show initial messages
      await Future.delayed(Duration(milliseconds: 500));
    } catch (e) {
      print('Error in version check: $e');
    }

    try {
      setState(() {
        _initializationStatus = "Initializing database...";
      });

      print("Initializing database...");
      final service = HeritageSiteService();

      // Initialize database with timeout protection
      try {
        await Future.delayed(Duration.zero, () async {
          await service.database;
        }).timeout(
          const Duration(seconds: 5),
          onTimeout: () {
            print("Database init timed out!");
            setState(() {
              _initializationStatus = "Database initialization taking longer than expected...";
            });
          },
        );
      } catch (e) {
        print("Database timeout: $e");
      }

      // Check if we need to load site data
      bool dataLoaded = await service.isDataAlreadyLoaded();

      if (!dataLoaded) {
        setState(() {
          _initializationStatus = "Loading heritage site data...";
        });

        // Load data with timeout protection
        try {
          await Future.delayed(Duration.zero, () async {
            await service.loadHeritageSiteDataFromAssets();
          }).timeout(
            const Duration(seconds: 30),
            onTimeout: () {
              print("Heritage site data loading timed out!");
              setState(() {
                _initializationStatus = "Data loading taking longer than expected...";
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
        print("Heritage site data already loaded, skipping data load");
      }

      print("Database initialization complete");
    } catch (e) {
      print("Error initializing database: $e");
      setState(() {
        _initializationStatus = "Error: Unable to initialize data";
      });
    }

    // Ensure the splash screen is shown for at least 2 seconds
    // This creates a smoother user experience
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
  // Changed to StatefulWidget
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
            // Add this
            title: 'HeritageSpot',
            theme: ThemeData(
              primarySwatch: Colors.deepOrange,
              fontFamily: 'Poppins',
              appBarTheme: const AppBarTheme(
                elevation: 0,
                backgroundColor: Colors.white,
                foregroundColor: Colors.black87,
                titleTextStyle: TextStyle(
                  color: Colors.black87,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
                iconTheme: IconThemeData(color: Colors.black87),
              ),
              elevatedButtonTheme: ElevatedButtonThemeData(
                style: ElevatedButton.styleFrom(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
            home: MainScreen(),
            routes: {'/main': (context) => MainScreen()},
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
