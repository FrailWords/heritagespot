import 'dart:convert';
import 'package:flutter/services.dart';

class AssetVerifier {
  static Future<List<String>> listAllAssets() async {
    try {
      final manifestContent = await rootBundle.loadString('AssetManifest.json');
      final Map<String, dynamic> manifestMap = json.decode(manifestContent);

      final List<String> assetPaths = manifestMap.keys.toList();
      assetPaths.sort();
      return assetPaths;
    } catch (e) {
      print('Error listing assets: $e');
      return [];
    }
  }

  static Future<bool> verifyAssetExists(String assetPath) async {
    try {
      await rootBundle.load(assetPath);
      return true;
    } catch (e) {
      print('Asset not found: $assetPath');
      return false;
    }
  }

  static Future<void> verifyTempleDataAssets() async {
    print('\n---- Verifying Temple Data Assets ----');

    // Check if temple_list.json exists
    final templeListExists = await verifyAssetExists('assets/data/temple_list.json');
    print('temple_list.json exists: $templeListExists');

    if (templeListExists) {
      try {
        final templeListJson = await rootBundle.loadString('assets/data/temple_list.json');
        final List<dynamic> templeList = json.decode(templeListJson);
        print('Temple list contains ${templeList.length} temples');

        // Check if each temple's JSON file exists
        for (var temple in templeList) {
          final templeId = temple['id'];
          final templePath = 'assets/data/temples/$templeId.json';
          final exists = await verifyAssetExists(templePath);
          print('$templePath exists: $exists');

          // Check if main image exists
          final mainImagePath = 'assets/images/$templeId/main.jpg';
          final mainImageExists = await verifyAssetExists(mainImagePath);
          print('$mainImagePath exists: $mainImageExists');
        }
      } catch (e) {
        print('Error verifying temple data: $e');
      }
    }

    print('---- Asset Verification Complete ----\n');
  }

  static Future<void> logPubspecAssets() async {
    print('\n---- Pubspec Assets Configuration ----');
    // This doesn't actually read the pubspec, but it's a reminder to check it
    print('Make sure your pubspec.yaml includes:');
    print('''
  assets:
    - assets/data/
    - assets/data/temple_list.json
    - assets/data/temples/
    - assets/images/
    - assets/images/guruvayur_krishna/
    - assets/images/meenakshi_madurai/
    # Add any other temple directories
''');
    print('---- Pubspec Check Complete ----\n');
  }
}