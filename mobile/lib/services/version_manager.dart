import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';

import '../config/env_config.dart';
import 'supabase_service.dart';

class VersionManager {
  static const String _versionKey = 'app_version';
  static const String _dataVersionKey = 'data_version';
  static const String _lastVersionCheckKey = 'last_version_check';

  static Future<bool> shouldClearCache() async {
    // In debug mode, always clear cache if requested
    if (kDebugMode) {
      final prefs = await SharedPreferences.getInstance();
      final shouldClear = prefs.getBool('debug_clear_cache') ?? false;
      if (shouldClear) {
        prefs.setBool('debug_clear_cache', false);
        return true;
      }
    }

    // In production, check app version
    final prefs = await SharedPreferences.getInstance();
    final currentVersion = prefs.getString(_versionKey);
    final packageInfo = await getAppVersion();

    if (currentVersion != packageInfo) {
      debugPrint(
        'New version detected ($currentVersion -> $packageInfo)',
      );
      await prefs.setString(_versionKey, packageInfo);
      return true;
    }

    // Check if it's time to check for data updates from Supabase
    return await shouldCheckForDataUpdates();
  }

  static Future<String> getAppVersion() async {
    try {
      // Mock version for development
      if (kDebugMode) {
        return '1.0.0';
      }

      // In production, get from package info
      return '1.0.0'; // Replace with actual package info
    } catch (e) {
      debugPrint('Error getting app version: $e');
      return '0.0.0';
    }
  }

  static Future<bool> shouldCheckForDataUpdates() async {
    final prefs = await SharedPreferences.getInstance();
    final lastCheck = prefs.getInt(_lastVersionCheckKey) ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;

    // Convert hours to milliseconds
    final checkInterval = EnvConfig.versionCheckIntervalHours * 60 * 60 * 1000;

    if (now - lastCheck >= checkInterval) {
      await prefs.setInt(_lastVersionCheckKey, now);
      return true;
    }

    return false;
  }

  static Future<int> getCurrentDataVersion() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_dataVersionKey) ?? 0;
  }

  static Future<void> setCurrentDataVersion(int version) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_dataVersionKey, version);
  }

  static Future<bool> checkForDataUpdates() async {
    try {
      final supabaseService = SupabaseService();
      await supabaseService.initialize();

      final currentVersion = await getCurrentDataVersion();
      final isNewVersion = await supabaseService.isNewVersionAvailable(
        currentVersion,
      );

      if (isNewVersion) {
        final latestVersion = await supabaseService.getLatestVersion();
        await setCurrentDataVersion(latestVersion);
        return true;
      }

      return false;
    } catch (e) {
      if (kDebugMode) {
        print('Error checking for data updates: $e');
      }
      // On error, assume no updates to prevent unnecessary operations
      return false;
    }
  }

  static Future<void> clearAllCaches() async {
    try {
      if (kDebugMode) {
        print('🗑️ Starting cache clearing...');
      }

      // Clear cached images
      final appDir = await getApplicationDocumentsDirectory();
      final cacheDir = Directory('${appDir.path}/heritage_cache');
      if (await cacheDir.exists()) {
        await cacheDir.delete(recursive: true);
        await cacheDir.create(recursive: true);
        if (kDebugMode) {
          print('✓ Cache directory cleared');
        }
      }

      // Clear shared preferences (except app version)
      final prefs = await SharedPreferences.getInstance();
      final appVersion = prefs.getString(_versionKey);
      await prefs.clear();

      // Restore app version to prevent full reset on next launch
      if (appVersion != null && !kDebugMode) {
        await prefs.setString(_versionKey, appVersion);
      }

      if (kDebugMode) {
        print('✓ Shared preferences cleared');
      }

      // Get latest version from Supabase
      try {
        final supabaseService = SupabaseService();
        await supabaseService.initialize();
        final latestVersion = await supabaseService.getLatestVersion();
        await setCurrentDataVersion(latestVersion);
        if (kDebugMode) {
          print('✓ Data version updated to: $latestVersion');
        }
      } catch (e) {
        if (kDebugMode) {
          print('Failed to update data version from Supabase: $e');
        }
        // Set to 0 to force refresh on next check
        await setCurrentDataVersion(0);
      }

      if (kDebugMode) {
        print('✅ All caches cleared successfully');
      }
    } catch (e) {
      print('❌ Error clearing caches: $e');
      rethrow;
    }
  }
}