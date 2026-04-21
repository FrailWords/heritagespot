import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;

class CachedImageManager {
  static final CachedImageManager _instance = CachedImageManager._internal();
  factory CachedImageManager() => _instance;
  CachedImageManager._internal();

  static const _storageBase =
      'https://oractcdaawvxljgdwcpt.supabase.co/storage/v1/object/public/site-images';

  Directory? _cacheDir;

  Future<Directory> get cacheDirectory async {
    if (_cacheDir != null) return _cacheDir!;
    final appDir = await getApplicationDocumentsDirectory();
    _cacheDir = Directory('${appDir.path}/image_cache');
    if (!await _cacheDir!.exists()) await _cacheDir!.create(recursive: true);
    return _cacheDir!;
  }

  // Returns an ImageProvider — bundled asset, cached file, or null (placeholder)
  Future<ImageProvider?> getImage(String siteId) async {
    // 1. Bundled WebP asset (always available offline)
    final assetPath = 'assets/images/sites/$siteId.webp';
    try {
      await rootBundle.load(assetPath);
      return AssetImage(assetPath);
    } catch (_) {
      // Not bundled — fall through to CDN cache
    }

    // 2. Previously downloaded CDN copy
    final cached = await _getCachedFile(siteId);
    if (cached != null) return FileImage(cached);

    // 3. Download from CDN and cache for next time
    final downloaded = await _downloadFromCdn(siteId);
    if (downloaded != null) return FileImage(downloaded);

    return null;
  }

  Future<File?> _getCachedFile(String siteId) async {
    final dir  = await cacheDirectory;
    final file = File(join(dir.path, '$siteId.jpg'));
    return file.existsSync() ? file : null;
  }

  Future<File?> _downloadFromCdn(String siteId) async {
    try {
      final url      = '$_storageBase/$siteId/main.jpg';
      final response = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return null;

      final dir  = await cacheDirectory;
      final file = File(join(dir.path, '$siteId.jpg'));
      await file.writeAsBytes(response.bodyBytes);
      return file;
    } catch (_) {
      return null;
    }
  }

  Future<void> clearAllCache() async {
    final dir = await cacheDirectory;
    if (await dir.exists()) {
      await dir.delete(recursive: true);
      await dir.create(recursive: true);
    }
  }
}
