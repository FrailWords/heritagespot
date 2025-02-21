import 'package:flutter/material.dart';
import 'package:mobile/screens/main_screen.dart';
import 'package:mobile/services/version_manager.dart';

void main() async {
  // Ensure Flutter bindings are initialized
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize FFI loader for SQLite
  // sqfliteFfiInit();
  // Set the database factory
  // databaseFactory = databaseFactoryFfi;

  try {
    // Version check and cache clearing
    if (await VersionManager.shouldClearCache()) {
      await VersionManager.clearAllCaches();
    }
  } catch (e) {
    print('Failed to clear cache: $e');
  }

  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Temple Guide',
      theme: ThemeData(primarySwatch: Colors.deepOrange, fontFamily: 'Poppins'),
      home: MainScreen(),
    );
  }
}
