import 'package:flutter/material.dart';
import 'package:mobile/providers/language_provider.dart';
import 'package:mobile/screens/main_screen.dart';
import 'package:mobile/screens/splash_screen.dart';
import 'package:mobile/services/temple_data_service.dart';
import 'package:mobile/services/version_manager.dart';
import 'package:provider/provider.dart';

void main() async {
  // Ensure Flutter bindings are initialized
  WidgetsFlutterBinding.ensureInitialized();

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

  runApp(MyApp());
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
            title: 'South Indian Temples',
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
            home: languageProvider.isLoading
                ? const SplashScreen()
                : MainScreen(),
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