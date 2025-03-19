import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

class VersionManager {
  static const String _versionKey = 'app_version';

  static Future<bool> shouldClearCache() async {
    // In debug mode, always clear cache
    if (kDebugMode) {
      print('Debug mode: Clearing cache on every launch');
      return true;
    }

    // In production, check version
    final prefs = await SharedPreferences.getInstance();
    final PackageInfo packageInfo = await PackageInfo.fromPlatform();
    final currentVersion = packageInfo.version;
    final storedVersion = prefs.getString(_versionKey);

    if (storedVersion != currentVersion) {
      print(
        'Production mode: New version detected ($storedVersion -> $currentVersion)',
      );
      await prefs.setString(_versionKey, currentVersion);
      return true;
    }
    return false;
  }

  static Future<void> clearAllCaches() async {
    try {
      print('🗑️ Starting cache clearing...');

      // Clear SQLite database
      final dbDir = await getDatabasesPath();
      final dbFile = File(join(dbDir, 'heritage_sites.db'));
      if (await dbFile.exists()) {
        await dbFile.delete();
        print('✓ SQLite database cleared');
      }

      // Clear cached images
      final appDir = await getApplicationDocumentsDirectory();
      final imageDir = Directory('${appDir.path}/images');
      if (await imageDir.exists()) {
        await imageDir.delete(recursive: true);
        print('✓ Cached images cleared');
      }

      // Clear shared preferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
      print('✓ Shared preferences cleared');

      // Save current version after clearing (only in production)
      if (!kDebugMode) {
        final PackageInfo packageInfo = await PackageInfo.fromPlatform();
        await prefs.setString(_versionKey, packageInfo.version);
        print('✓ New version saved: ${packageInfo.version}');
      }

      print('✅ All caches cleared successfully');
    } catch (e) {
      print('❌ Error clearing caches: $e');
      // Rethrow to handle in the UI if needed
      rethrow;
    }
  }
}
