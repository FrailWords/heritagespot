import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class CachedImageManager {
  static final CachedImageManager _instance = CachedImageManager._internal();
  factory CachedImageManager() => _instance;
  CachedImageManager._internal();

  // Returns the bundled WebP asset for a site, or null if not bundled.
  Future<ImageProvider?> getImage(String siteId) async {
    final assetPath = 'assets/images/sites/$siteId.webp';
    try {
      await rootBundle.load(assetPath);
      return AssetImage(assetPath);
    } catch (_) {
      return null;
    }
  }
}
