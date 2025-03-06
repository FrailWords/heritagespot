import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

class CachedImageManager {
  static final CachedImageManager _instance = CachedImageManager._internal();
  factory CachedImageManager() => _instance;
  CachedImageManager._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    try {
      String path = join(await getDatabasesPath(), 'image_cache.db');
      return await openDatabase(
        path,
        version: 1,
        onCreate: _createDb,
      );
    } catch (e) {
      print('Image cache database initialization error: $e');
      rethrow;
    }
  }

  Future<void> _createDb(Database db, int version) async {
    await db.execute('''
      CREATE TABLE cached_images(
        key TEXT PRIMARY KEY,
        local_path TEXT NOT NULL,
        last_accessed INTEGER NOT NULL
      )
    ''');
  }

  // Get cached image path or extract if not cached
  Future<String?> getImagePath(String templeId, String imageName) async {
    final cacheKey = '$templeId/$imageName';

    try {
      // First check if it's already in the cache
      final cachedPath = await _getCachedImagePath(cacheKey);
      if (cachedPath != null) {
        return cachedPath;
      }

      // Otherwise extract it from the assets bundle
      return await _extractImageFromAssets(templeId, imageName);
    } catch (e) {
      print('Error getting image: $e');
      return null;
    }
  }

  Future<String?> _getCachedImagePath(String cacheKey) async {
    final db = await database;
    final result = await db.query(
      'cached_images',
      where: 'key = ?',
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
          where: 'key = ?',
          whereArgs: [cacheKey],
        );
        return localPath;
      }
    }
    return null;
  }

  Future<String?> _extractImageFromAssets(String templeId, String imageName) async {
    try {
      final cacheKey = '$templeId/$imageName';
      final assetPath = 'assets/images/$cacheKey';

      // Check if asset exists
      final assetExists = await _checkAssetExists(assetPath);
      if (!assetExists) {
        print('Asset does not exist: $assetPath');
        return null;
      }

      // Load the asset
      final ByteData data = await rootBundle.load(assetPath);
      final dir = await getApplicationDocumentsDirectory();
      final imageDir = Directory('${dir.path}/images');

      // Create the directory if it doesn't exist
      if (!await imageDir.exists()) {
        await imageDir.create(recursive: true);
      }

      // Save the image to local storage
      final targetPath = join(imageDir.path, cacheKey.replaceAll('/', '_'));
      final file = File(targetPath);
      await file.writeAsBytes(data.buffer.asUint8List());

      // Save to database
      final db = await database;
      await db.insert('cached_images', {
        'key': cacheKey,
        'local_path': targetPath,
        'last_accessed': DateTime.now().millisecondsSinceEpoch,
      }, conflictAlgorithm: ConflictAlgorithm.replace);

      return targetPath;
    } catch (e) {
      print('Error extracting image from assets: $e');
      return null;
    }
  }

  Future<bool> _checkAssetExists(String assetPath) async {
    try {
      await rootBundle.load(assetPath);
      return true;
    } catch (e) {
      return false;
    }
  }

  // Use a placeholder image if the actual image can't be found
  Future<String?> getPlaceholderPath() async {
    return await _extractImageFromAssets('common', 'placeholder.jpg');
  }

  // Clear old cached images (e.g., after 30 days of non-use)
  Future<void> clearOldCache() async {
    try {
      final db = await database;
      final thirtyDaysAgo = DateTime.now()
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

      print('Cleared ${oldImages.length} old cached images');
    } catch (e) {
      print('Error clearing old cache: $e');
    }
  }
}