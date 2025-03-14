import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:path/path.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../models/language.dart';
import '../models/region.dart';
import '../models/temple.dart';
import 'location_service.dart';

/// Consolidated service that handles all temple data operations
class TempleDataService {
  static Database? _database;
  final _locationService = LocationService();

  // Default language code
  static const String DEFAULT_LANGUAGE = 'eng_Latn';

  // Singleton instance
  static final TempleDataService _instance = TempleDataService._internal();

  factory TempleDataService() => _instance;

  TempleDataService._internal();

  List<Temple> _cachedSearchResults = [];

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    try {
      String path = join(await getDatabasesPath(), 'temple_guide.db');
      return await openDatabase(
        path,
        version: 2,
        onCreate: _createDb,
        onUpgrade: _upgradeDb,
      );
    } catch (e) {
      print('Database initialization error: $e');
      // If database is readonly, delete it and try again
      if (e.toString().contains('SQLITE_READONLY_DBMOVED')) {
        print('Attempting to recover from readonly database...');
        String path = join(await getDatabasesPath(), 'temple_guide.db');
        await deleteDatabase(path);
        return await openDatabase(path, version: 2, onCreate: _createDb);
      }
      rethrow;
    }
  }

  Future<void> _createDb(Database db, int version) async {
    // Create languages table
    await db.execute('''
      CREATE TABLE languages(
        code TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        native_name TEXT NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1
      )
    ''');

    // Create temples table with language support
    await db.execute('''
      CREATE TABLE temples(
        id TEXT NOT NULL,
        language_code TEXT NOT NULL,
        name TEXT NOT NULL,
        location_data TEXT NOT NULL,
        history_data TEXT NOT NULL,
        architecture_data TEXT NOT NULL,
        deities_data TEXT NOT NULL,
        visiting_info_data TEXT NOT NULL,
        significance_data TEXT NOT NULL,
        festivals_data TEXT NOT NULL,
        common_queries_data TEXT NOT NULL,
        last_updated INTEGER,
        PRIMARY KEY (id, language_code),
        FOREIGN KEY (language_code) REFERENCES languages(code)
      )
    ''');

    // Create cached_images table
    await db.execute('''
      CREATE TABLE cached_images(
        url TEXT PRIMARY KEY,
        local_path TEXT NOT NULL,
        last_accessed INTEGER NOT NULL
      )
    ''');

    // Insert default languages
    await _insertDefaultLanguages(db);
  }

  Future<void> _upgradeDb(Database db, int oldVersion, int newVersion) async {
    // Handle database migrations
    if (oldVersion < 2) {
      // Migration from version 1 to 2: Add language support
      // Backup old temples data
      final oldTemples = await db.query('temples');

      // Drop old temples table
      await db.execute('DROP TABLE IF EXISTS temples');

      // Create new languages table
      await db.execute('''
        CREATE TABLE languages(
          code TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          native_name TEXT NOT NULL,
          is_active INTEGER NOT NULL DEFAULT 1
        )
      ''');

      // Create new temples table with language support
      await db.execute('''
        CREATE TABLE temples(
          id TEXT NOT NULL,
          language_code TEXT NOT NULL,
          name TEXT NOT NULL,
          location_data TEXT NOT NULL,
          history_data TEXT NOT NULL,
          architecture_data TEXT NOT NULL,
          deities_data TEXT NOT NULL,
          visiting_info_data TEXT NOT NULL,
          significance_data TEXT NOT NULL,
          festivals_data TEXT NOT NULL,
          common_queries_data TEXT NOT NULL,
          last_updated INTEGER,
          PRIMARY KEY (id, language_code),
          FOREIGN KEY (language_code) REFERENCES languages(code)
        )
      ''');

      // Insert default languages
      await _insertDefaultLanguages(db);

      // Restore old temples data as DEFAULT_LANGUAGE
      for (final oldTemple in oldTemples) {
        await db.insert('temples', {
          'id': oldTemple['id'],
          'language_code': DEFAULT_LANGUAGE,
          'name': oldTemple['name'],
          'location_data': oldTemple['location_data'],
          'history_data': oldTemple['history_data'],
          'architecture_data': oldTemple['architecture_data'],
          'deities_data': oldTemple['deities_data'],
          'visiting_info_data': oldTemple['visiting_info_data'],
          'significance_data': oldTemple['significance_data'],
          'festivals_data': oldTemple['festivals_data'],
          'common_queries_data': oldTemple['common_queries_data'],
          'last_updated': oldTemple['last_updated'],
        });
      }
    }
  }

  Future<void> _insertDefaultLanguages(Database db) async {
    print("Starting language insertion...");
    try {
      final count = Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM languages'),
      );
      print("Current language count: $count");

      for (final languageCode in Language.allCodes) {
        try {
          final language = Language(
            code: languageCode,
            name: Language.getName(languageCode),
            nativeName: Language.getNativeName(languageCode),
          );
          print("Inserting language: ${language.code}");
          await db.insert(
            'languages',
            language.toMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        } catch (e) {
          print("Failed to insert ${languageCode}: $e");
        }
      }

      // Verify insertion
      final newCount = Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM languages'),
      );
      print("New language count: $newCount");
    } catch (e) {
      print("Language insertion error: $e");
    }
  }

  // Get current language code
  Future<String> getCurrentLanguageCode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('current_language') ?? DEFAULT_LANGUAGE;
  }

  // Set current language code
  Future<void> setCurrentLanguageCode(String languageCode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('current_language', languageCode);
  }

  // Get all available languages
  Future<List<Language>> getLanguages() async {
    try {
      final db = await database;
      // Add timeout
      final maps = await db
          .query('languages', orderBy: 'name')
          .timeout(const Duration(seconds: 5), onTimeout: () => []);

      // If empty, insert languages and try again
      if (maps.isEmpty) {
        print("No languages found, inserting default set");
        await _insertDefaultLanguages(db);
        return getLanguages();
      }

      return List.generate(maps.length, (i) {
        return Language.fromMap(maps[i]);
      });
    } catch (e) {
      print("ERROR in getLanguages: $e");
      // Return default languages on error
      return Language.allCodes
          .map(
            (code) => Language(
              code: code,
              name: Language.getName(code),
              nativeName: Language.getNativeName(code),
            ),
          )
          .toList();
    }
  }

  // Check if translations exist for a language
  // In TempleDataService
  Future<bool> hasTranslations(String languageCode) async {
    final db = await database;
    final count = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM temples WHERE language_code = ?',
        [languageCode],
      ),
    );

    print("Translation check for $languageCode: found ${count ?? 0} temples");

    // Check file system directly for language files
    try {
      final manifestContent = await rootBundle.loadString('AssetManifest.json');
      final Map<String, dynamic> manifest = json.decode(manifestContent);
      final templeFiles =
          manifest.keys
              .where(
                (k) =>
                    k.contains('temples/') && k.endsWith('/$languageCode.json'),
              )
              .toList();

      print(
        "File system check: found ${templeFiles.length} temple files for $languageCode",
      );
      print("Example files: ${templeFiles.take(3).join(', ')}");
    } catch (e) {
      print("Error checking manifest: $e");
    }

    return count != null && count > 0;
  }

  Future<void> saveTemple(Temple temple, String languageCode) async {
    final db = await database;
    await db.insert('temples', {
      'id': temple.id,
      'language_code': languageCode,
      'name': temple.name,
      'location_data': json.encode(temple.location.toJson()),
      'history_data': json.encode(temple.history.toJson()),
      'architecture_data': json.encode(temple.architecture.toJson()),
      'deities_data': json.encode(
        temple.deities.map((d) => d.toJson()).toList(),
      ),
      'visiting_info_data': json.encode(temple.visitingInfo.toJson()),
      'significance_data': json.encode(temple.significance.toJson()),
      'festivals_data': json.encode(
        temple.festivals.map((f) => f.toJson()).toList(),
      ),
      'common_queries_data': json.encode(
        temple.commonQueries.map((q) => q.toJson()).toList(),
      ),
      'last_updated': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Temple>> getNearbyTemples(
    double lat,
    double lon,
    double radiusInKm, {
    String? languageCode,
  }) async {
    final db = await database;
    final lang = languageCode ?? await getCurrentLanguageCode();

    print("🔍 Looking for temples in language: $lang");

    final temples = await db.query(
      'temples',
      where: 'language_code = ?',
      whereArgs: [lang],
    );

    print("🔍 Total temples found in database: ${temples.length}");

    if (temples.isEmpty && lang != DEFAULT_LANGUAGE) {
      print(
        "🔍 No temples found in $lang, falling back to ${DEFAULT_LANGUAGE}",
      );
      return getNearbyTemples(
        lat,
        lon,
        radiusInKm,
        languageCode: DEFAULT_LANGUAGE,
      );
    }

    final nearbyTemples =
        temples.map((data) => _createTempleFromData(data)).where((temple) {
          final distanceInKm = _locationService.calculateDistance(
            lat,
            lon,
            temple.location.latitude,
            temple.location.longitude,
          );
          return distanceInKm <= radiusInKm;
        }).toList();

    // Sort by distance
    nearbyTemples.sort((a, b) {
      final distanceA = _locationService.calculateDistance(
        lat,
        lon,
        a.location.latitude,
        a.location.longitude,
      );
      final distanceB = _locationService.calculateDistance(
        lat,
        lon,
        b.location.latitude,
        b.location.longitude,
      );
      return distanceA.compareTo(distanceB); // Ascending order
    });

    print("✅ Found ${nearbyTemples.length} temples within radius");
    return nearbyTemples;
  }

  Temple _createTempleFromData(Map<String, dynamic> data) {
    final locationData = json.decode(data['location_data'] as String);
    final historyData = json.decode(data['history_data'] as String);
    final architectureData = json.decode(data['architecture_data'] as String);
    final deitiesData = json.decode(data['deities_data'] as String) as List;
    final visitingInfoData = json.decode(data['visiting_info_data'] as String);
    final significanceData = json.decode(data['significance_data'] as String);
    final festivalsData = json.decode(data['festivals_data'] as String) as List;
    final commonQueriesData =
        json.decode(data['common_queries_data'] as String) as List;

    return Temple.fromJson({
      'id': data['id'],
      'name': data['name'],
      'location': locationData,
      'history': historyData,
      'architecture': architectureData,
      'deities': deitiesData,
      'visiting_info': visitingInfoData,
      'significance': significanceData,
      'festivals': festivalsData,
      'common_queries': commonQueriesData,
    });
  }

  Future<Temple?> getTemple(String id, {String? languageCode}) async {
    // First try the database
    final db = await database;
    final lang = languageCode ?? await getCurrentLanguageCode();

    final temples = await db.query(
      'temples',
      where: 'id = ? AND language_code = ?',
      whereArgs: [id, lang],
    );

    // If no temple found in the requested language, try to fall back to the default language
    if (temples.isEmpty && lang != DEFAULT_LANGUAGE) {
      print("Temple not found in $lang, falling back to ${DEFAULT_LANGUAGE}");
      return getTemple(id, languageCode: DEFAULT_LANGUAGE);
    }

    if (temples.isNotEmpty) {
      return _createTempleFromData(temples.first);
    }

    // If not in database, try loading from assets using the new structure
    try {
      // Find which region/state this temple belongs to
      final regions = await loadRegionalTempleData();
      for (final region in regions) {
        for (final state in region.states) {
          if (state.templeIds.contains(id)) {
            // Construct path based on region/state structure
            final assetPath =
                'assets/data/${_capitalizeWithUnderscore(region.id)}/${state.id}/$id/$lang.json';

            try {
              final String templeDataJson = await rootBundle.loadString(
                assetPath,
              );
              final templeData = json.decode(templeDataJson);
              final temple = Temple.fromJson(templeData);

              // Cache in database for future use
              await saveTemple(temple, lang);

              return temple;
            } catch (e) {
              // Try again with default language
              if (lang != DEFAULT_LANGUAGE) {
                final defaultPath =
                    'assets/data/${_capitalizeWithUnderscore(region.id)}/${state.id}/$id/${DEFAULT_LANGUAGE}.json';
                try {
                  final String templeDataJson = await rootBundle.loadString(
                    defaultPath,
                  );
                  final templeData = json.decode(templeDataJson);
                  final temple = Temple.fromJson(templeData);

                  // Cache in database for future use
                  await saveTemple(temple, DEFAULT_LANGUAGE);

                  return temple;
                } catch (e) {
                  print(
                    'Temple file not found for $id in default language: $e',
                  );
                }
              }
            }
          }
        }
      }
    } catch (e) {
      print('Error loading temple from assets: $e');
    }

    return null;
  }

  // Helper method to convert region ID to proper directory name format
  String _capitalizeWithUnderscore(String input) {
    final parts = input.split('_');
    final capitalized = parts
        .map((part) => part[0].toUpperCase() + part.substring(1))
        .join('_');
    return capitalized;
  }

  Future<List<Temple>> getAllTemples({String? languageCode}) async {
    final db = await database;
    final lang = languageCode ?? await getCurrentLanguageCode();

    final temples = await db.query(
      'temples',
      where: 'language_code = ?',
      whereArgs: [lang],
    );

    print("📚 Raw database records in $lang: ${temples.length}");

    // If no temples found in the requested language, fall back to the default language
    if (temples.isEmpty && lang != DEFAULT_LANGUAGE) {
      print("No temples found in $lang, falling back to ${DEFAULT_LANGUAGE}");
      return getAllTemples(languageCode: DEFAULT_LANGUAGE);
    }

    return temples.map((data) => _createTempleFromData(data)).toList();
  }

  // Load temple data from JSON assets and save to database
  Future<void> loadTempleDataFromAssets() async {
    try {
      final db = await database;

      print("Checking if data is already loaded");
      final count = Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM languages'),
      );

      if (count != null && count > 0) {
        print('Languages already in database: $count');
      } else {
        print('Languages table empty, adding default languages');
        for (final languageCode in Language.allCodes) {
          try {
            final language = Language(
              code: languageCode,
              name: Language.getName(languageCode),
              nativeName: Language.getNativeName(languageCode),
            );
            await db.insert('languages', language.toMap());
            print('Added language: ${language.code}');
          } catch (e) {
            print('Error adding language ${languageCode}: $e');
          }
        }
      }

      final templeCount = Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM temples'),
      );

      if (templeCount != null && templeCount > 0) {
        print('Temple data already loaded');
        return;
      }

      print('Loading temple data from organized structure');

      // Load the regional temple data to get all temple IDs by region/state
      final regions = await loadRegionalTempleData();

      for (final region in regions) {
        for (final state in region.states) {
          for (final templeId in state.templeIds) {
            print(
              'Processing temple: $templeId in ${state.name}, ${region.name}',
            );

            // Get all available languages for this temple
            for (final languageCode in Language.allCodes) {
              final assetPath =
                  'assets/data/${_capitalizeWithUnderscore(region.id)}/${state.id}/$templeId/$languageCode.json';

              try {
                final String templeDataJson = await rootBundle.loadString(
                  assetPath,
                );
                print('Loaded temple data for $templeId in $languageCode');

                final templeData = json.decode(templeDataJson);
                final temple = Temple.fromJson(templeData);

                // Save to database
                await saveTemple(temple, languageCode);
                print('Saved temple: ${temple.name} in $languageCode');
              } catch (e) {
                // Skip languages without files
              }
            }
          }
        }
      }
    } catch (e) {
      print('Top-level error in loadTempleDataFromAssets: $e');
    }
  }

  /// Cache search results and query for returning from temple details
  void cacheSearchResults(List<Temple> results, String query) {
    _cachedSearchResults = List.from(
      results,
    ); // Create a copy to avoid reference issues
  }

  /// Get cached search results
  List<Temple> getCachedSearchResults() {
    return _cachedSearchResults;
  }

  /// Check if we have cached results
  bool hasCachedResults() {
    return _cachedSearchResults.isNotEmpty;
  }

  /// Clear the search cache (for example, when changing language)
  void clearSearchCache() {
    _cachedSearchResults = [];
  }

  // Load the temple list and organize by regions/states
  Future<List<Region>> loadRegionalTempleData({String? languageCode}) async {
    // Get all regions with empty temple lists
    final regions = Region.getAllRegions();

    try {
      final String templeListJson = await rootBundle.loadString(
        'assets/data/temple_list.json',
      );
      final List<dynamic> templeList = json.decode(templeListJson);

      // Load the mapping of temples to their regions/states
      final manifestContent = await rootBundle.loadString('AssetManifest.json');
      final Map<String, dynamic> manifest = json.decode(manifestContent);

      // Look for directory patterns in the manifest that match our structure
      for (final assetPath in manifest.keys) {
        // Example pattern: assets/data/South_India/tamil_nadu/meenakshi_madurai/
        if (assetPath.contains('assets/data/') &&
            assetPath.contains('_India/')) {
          // Extract temple data
          final pathParts = assetPath.split('/');
          if (pathParts.length >= 5) {
            final regionId =
                pathParts[2].toLowerCase(); // South_India -> south_india
            final stateId = pathParts[3]; // tamil_nadu

            // Only process if this is a temple directory, not a file
            if (pathParts.length > 5) {
              final templeId = pathParts[4]; // meenakshi_madurai

              // Find the region and state and add the temple
              for (final region in regions) {
                if (region.id == regionId) {
                  final state = region.getStateById(stateId);
                  if (state != null) {
                    state.addTempleId(templeId);
                  }
                  break;
                }
              }
            }
          }
        }
      }

      return regions;
    } catch (e) {
      print('Error loading regional temple data: $e');
      return regions; // Return empty regions on error
    }
  }

  // Get all temples for a specific region
  Future<List<Temple>> getTemplesByRegion(
    String regionId, {
    String? languageCode,
  }) async {
    final lang = languageCode ?? await getCurrentLanguageCode();
    final temples = <Temple>[];

    try {
      final regions = await loadRegionalTempleData();
      final region = regions.firstWhere((r) => r.id == regionId);

      for (final state in region.states) {
        temples.addAll(await getTemplesByState(state.id, languageCode: lang));
      }

      return temples;
    } catch (e) {
      print('Error getting temples by region: $e');
      return [];
    }
  }

  // Get all temples for a specific state
  Future<List<Temple>> getTemplesByState(
    String stateId, {
    String? languageCode,
  }) async {
    final lang = languageCode ?? await getCurrentLanguageCode();
    final temples = <Temple>[];

    try {
      final regions = await loadRegionalTempleData();

      for (final region in regions) {
        final state = region.getStateById(stateId);
        if (state != null) {
          for (final templeId in state.templeIds) {
            final temple = await getTemple(templeId, languageCode: lang);
            if (temple != null) {
              temples.add(temple);
            }
          }
          break;
        }
      }

      return temples;
    } catch (e) {
      print('Error getting temples by state: $e');
      return [];
    }
  }
}
