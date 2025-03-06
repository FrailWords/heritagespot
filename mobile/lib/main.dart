import 'package:flutter/material.dart';
import 'package:mobile/screens/main_screen.dart';
import 'package:mobile/services/version_manager.dart';
import 'package:mobile/utils/asset_verifier.dart';

void main() async {
  // Ensure Flutter bindings are initialized
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // Version check and cache clearing
    if (await VersionManager.shouldClearCache()) {
      await VersionManager.clearAllCaches();
    }

    // Verify temple data assets to help diagnose loading issues
    await AssetVerifier.verifyTempleDataAssets();
  } catch (e) {
    print('Initialization error: $e');
  }

  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Temple Guide',
      theme: ThemeData(
        primarySwatch: Colors.deepOrange,
        fontFamily: 'Poppins',
        cardTheme: CardTheme(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          clipBehavior: Clip.antiAlias,
        ),
      ),
      home: MainScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}