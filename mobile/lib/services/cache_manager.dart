import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../config/app_config.dart';

class CacheManager {
  static final CacheManager _instance = CacheManager._internal();

  factory CacheManager() => _instance;

  CacheManager._internal();

  Future<String?> getCachedImagePath(String cacheKey) async {
    final db = await _getDatabase();
    final result = await db.query(
      'cached_images',
      where: 'url = ?',
      whereArgs: [cacheKey],
    );

    if (result.isNotEmpty) {
      final localPath = result.first['local_path'] as String;
      final file = File(localPath);
      if (await file.exists()) {
        // Update last accessed time
        await db.update(
          'cached_images',
          {'last_accessed': DateTime.now().millisecondsSinceEpoch},
          where: 'url = ?',
          whereArgs: [cacheKey],
        );
        return localPath;
      }
    }
    return null;
  }

  String _buildImageUrl(String templeId, String imageName) {
    return '${AppConfig.apiUrl}/images/$templeId/$imageName';
  }

  Future<String> cacheImage(
    String cacheKey,
    String imageName, {
    String? templeId,
  }) async {
    final existingPath = await getCachedImagePath(cacheKey);
    if (existingPath != null) return existingPath;

    try {
      final imageUrl =
          templeId != null
              ? _buildImageUrl(templeId, imageName)
              : imageName; // If no templeId, assume full URL is provided

      final response = await http.get(Uri.parse(imageUrl));
      if (response.statusCode != 200) {
        throw Exception('Failed to load image: ${response.statusCode}');
      }

      final dir = await getApplicationDocumentsDirectory();
      final filename = '${cacheKey.hashCode}.jpg';
      final localPath = join(dir.path, 'images', filename);

      // Ensure directory exists
      await Directory(join(dir.path, 'images')).create(recursive: true);

      // Save image
      final file = File(localPath);
      await file.writeAsBytes(response.bodyBytes);

      // Save to database
      final db = await _getDatabase();
      await db.insert('cached_images', {
        'url': cacheKey,
        'local_path': localPath,
        'last_accessed': DateTime.now().millisecondsSinceEpoch,
      }, conflictAlgorithm: ConflictAlgorithm.replace);

      return localPath;
    } catch (e) {
      print('Error caching image: $e');
      rethrow;
    }
  }

  Future<void> cacheData(
    String key,
    dynamic data,
    Duration expiryDuration,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      key,
      json.encode({
        'data': data,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
        'expiry': expiryDuration.inMilliseconds,
      }),
    );
  }

  Future<dynamic> getCachedData(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString(key);
    if (cached != null) {
      final data = json.decode(cached);
      final timestamp = data['timestamp'] as int;
      final expiry = data['expiry'] as int;

      if (DateTime.now().millisecondsSinceEpoch - timestamp < expiry) {
        return data['data'];
      }
    }
    return null;
  }

  Future<Database> _getDatabase() async {
    return openDatabase(
      join(await getDatabasesPath(), 'image_cache.db'),
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE cached_images(
            url TEXT PRIMARY KEY,
            local_path TEXT NOT NULL,
            last_accessed INTEGER NOT NULL
          )
        ''');
      },
    );
  }

  Future<void> clearOldCache() async {
    final db = await _getDatabase();
    final thirtyDaysAgo =
        DateTime.now()
            .subtract(const Duration(days: 30))
            .millisecondsSinceEpoch;

    final oldImages = await db.query(
      'cached_images',
      where: 'last_accessed < ?',
      whereArgs: [thirtyDaysAgo],
    );

    for (final image in oldImages) {
      final file = File(image['local_path'] as String);
      if (await file.exists()) {
        await file.delete();
      }
    }

    await db.delete(
      'cached_images',
      where: 'last_accessed < ?',
      whereArgs: [thirtyDaysAgo],
    );

    // Clear old SharedPreferences data
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys();
    for (final key in keys) {
      final cached = prefs.getString(key);
      if (cached != null) {
        final data = json.decode(cached);
        final timestamp = data['timestamp'] as int;
        final expiry = data['expiry'] as int;

        if (DateTime.now().millisecondsSinceEpoch - timestamp > expiry) {
          await prefs.remove(key);
        }
      }
    }
  }
}
