import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;

import 'supabase_service.dart';

class CachedImageManager {
  static final CachedImageManager _instance = CachedImageManager._internal();

  factory CachedImageManager() => _instance;

  CachedImageManager._internal();

  final _supabaseService = SupabaseService();
  Directory? _cacheDir;

  // Initialize cache directory
  Future<Directory> get cacheDirectory async {
    if (_cacheDir != null) return _cacheDir!;

    final appDir = await getApplicationDocumentsDirectory();
    _cacheDir = Directory('${appDir.path}/image_cache');

    if (!await _cacheDir!.exists()) {
      await _cacheDir!.create(recursive: true);
    }

    return _cacheDir!;
  }

  // Get cached image path or download from Supabase
  Future<String?> getImagePath(String heritageSiteId, String imageName) async {
    final cacheKey = '$heritageSiteId/$imageName';

    try {
      // First check if it's already in the cache
      final cachedPath = await _getCachedImagePath(cacheKey);
      if (cachedPath != null) {
        return cachedPath;
      }

      // If not in cache, try to download from Supabase
      return await _downloadImageFromSupabase(heritageSiteId, imageName);
    } catch (e) {
      print('Error getting image: $e');
      return null;
    }
  }

  Future<String?> _getCachedImagePath(String cacheKey) async {
    final cacheDir = await cacheDirectory;
    final localPath = '${cacheDir.path}/${cacheKey.replaceAll('/', '_')}';
    final file = File(localPath);

    if (await file.exists()) {
      return localPath;
    }

    return null;
  }

  Future<String?> _downloadImageFromSupabase(
      String siteId,
      String imageName,
      ) async {
    try {
      await _supabaseService.initialize();

      // Get image URL from Supabase
      final imageUrl = _supabaseService.getImageUrl(siteId, imageName);

      // Download the image
      final response = await http.get(Uri.parse(imageUrl));
      if (response.statusCode != 200) {
        throw Exception('Failed to download image: ${response.statusCode}');
      }

      // Save to local cache
      final cacheDir = await cacheDirectory;
      final cacheKey = '$siteId/$imageName';
      final targetPath = '${cacheDir.path}/${cacheKey.replaceAll('/', '_')}';
      final file = File(targetPath);
      await file.writeAsBytes(response.bodyBytes);

      return targetPath;
    } catch (e) {
      print('Error downloading image from Supabase: $e');
      return null;
    }
  }

  // Use a placeholder image if the actual image can't be found
  Future<String?> getPlaceholderPath() async {
    try {
      final placeholderAsset = 'assets/images/common/placeholder.jpg';
      final cacheDir = await cacheDirectory;
      final targetPath = '${cacheDir.path}/placeholder.jpg';
      final file = File(targetPath);

      if (await file.exists()) {
        return targetPath;
      }

      // Extract from assets
      final ByteData data = await rootBundle.load(placeholderAsset);
      await file.writeAsBytes(data.buffer.asUint8List());

      return targetPath;
    } catch (e) {
      print('Error getting placeholder: $e');
      return null;
    }
  }

  // Clear old cached images
  Future<void> clearOldCache({int daysOld = 30}) async {
    try {
      final cacheDir = await cacheDirectory;
      final cutoffDate = DateTime.now().subtract(Duration(days: daysOld));

      await for (final entity in cacheDir.list()) {
        if (entity is File) {
          final stat = await entity.stat();
          if (stat.modified.isBefore(cutoffDate)) {
            await entity.delete();
          }
        }
      }

      print('Cleared old cached images');
    } catch (e) {
      print('Error clearing old cache: $e');
    }
  }

  // Clear all cached images
  Future<void> clearAllCache() async {
    try {
      final cacheDir = await cacheDirectory;

      if (await cacheDir.exists()) {
        await cacheDir.delete(recursive: true);
        await cacheDir.create(recursive: true);
      }

      print('Cleared all cached images');
    } catch (e) {
      print('Error clearing all cache: $e');
    }
  }
}