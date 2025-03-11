import 'package:flutter/material.dart';
import './providers/language_provider.dart';
import './screens/main_screen.dart';
import './screens/splash_screen.dart';
import './services/temple_data_service.dart';
import './services/version_manager.dart';
import 'package:provider/provider.dart';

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

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    try {
      // Version check and cache clearing
      if (await VersionManager.shouldClearCache()) {
        await VersionManager.clearAllCaches();
      }
    } catch (e) {
      print('Error clearing cache: $e');
    }

    // Force database init with timeout
    try {
      print("Initializing database...");
      final service = TempleDataService();

      // Use Future with timeout
      await Future.delayed(Duration.zero, () async {
        await service.database;
      }).timeout(
        const Duration(seconds: 5),
        onTimeout: () {
          print("Database init timed out!");
        },
      );

      print("Database initialized");
    } catch (e) {
      print("Error initializing database: $e");
    }

    // Ensure the splash screen is shown for at least 2 seconds
    await Future.delayed(Duration(seconds: 2));

    if (mounted) {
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
        theme: ThemeData(
          primarySwatch: Colors.deepOrange,
          fontFamily: 'Poppins',
        ),
        home: SplashScreen(),
      );
    } else {
      return MyApp();
    }
  }
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => LanguageProvider())
      ],
      child: Consumer<LanguageProvider>(
        builder: (context, languageProvider, _) {
          return MaterialApp(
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