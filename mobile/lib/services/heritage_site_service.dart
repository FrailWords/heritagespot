import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../models/heritage_site.dart';
import '../models/language.dart';
import '../models/region.dart';
import 'location_service.dart';

/// Consolidated service that handles all heritage site data operations
class HeritageSiteService {
  static Database? _database;
  final _locationService = LocationService();

  // Default language code
  static const String DEFAULT_LANGUAGE = 'eng_Latn';

  // Singleton instance
  static final HeritageSiteService _instance = HeritageSiteService._internal();

  factory HeritageSiteService() => _instance;

  HeritageSiteService._internal();

  List<HeritageSite> _cachedSearchResults = [];

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  // Optimize the _initDatabase method to avoid unnecessary operations
  Future<Database> _initDatabase() async {
    try {
      String path = join(await getDatabasesPath(), 'heritage_guide.db');
      final prefs = await SharedPreferences.getInstance();
      final isFirstRun = prefs.getBool('first_app_run') ?? true;

      // Only delete the database on first run (installation)
      if (isFirstRun) {
        if (await databaseExists(path)) {
          await deleteDatabase(path);
          if (kDebugMode) {
            print('Existing database deleted for fresh installation');
          }
        }

        // Set first run flag to false
        await prefs.setBool('first_app_run', false);

        if (kDebugMode) {
          print('First run detected - database initialized');
        }
      }

      // Open the database (will create if it doesn't exist)
      return await openDatabase(
        path,
        version: 5,
        onCreate: _createDb,
        onUpgrade: _upgradeDb,
      );
    } catch (e) {
      if (kDebugMode) {
        print('Database initialization error: $e');
      }
      // Error handling for database issues
      if (e.toString().contains('SQLITE_READONLY_DBMOVED')) {
        if (kDebugMode) {
          print('Attempting to recover from readonly database...');
        }
        String path = join(await getDatabasesPath(), 'heritage_guide.db');
        await deleteDatabase(path);
        return await openDatabase(path, version: 5, onCreate: _createDb);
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

    // Create heritage_sites table with language support and site type
    await db.execute('''
      CREATE TABLE heritage_sites(
        id TEXT NOT NULL,
        language_code TEXT NOT NULL,
        type TEXT NOT NULL DEFAULT 'temple',
        name TEXT NOT NULL,
        location_data TEXT NOT NULL,
        history_data TEXT NOT NULL,
        architecture_data TEXT NOT NULL,
        deities_data TEXT,
        saints_data TEXT,
        historical_figures_data TEXT,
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
    if (kDebugMode) {
      print('Upgrading database from version $oldVersion to $newVersion');
    }

    // Handle database migrations
    if (oldVersion < newVersion) {
      // Drop old table
      await db.execute('DROP TABLE IF EXISTS heritage_sites');

      // Create new heritage_sites table with heritage site 'type' support
      await db.execute('''
        CREATE TABLE heritage_sites(
          id TEXT NOT NULL,
          language_code TEXT NOT NULL,
          type TEXT NOT NULL DEFAULT 'temple',
          name TEXT NOT NULL,
          location_data TEXT NOT NULL,
          history_data TEXT NOT NULL,
          architecture_data TEXT NOT NULL,
          deities_data TEXT,
          saints_data TEXT,
          historical_figures_data TEXT,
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
  Future<bool> hasTranslations(String languageCode) async {
    final db = await database;
    final count = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM heritage_sites WHERE language_code = ?',
        [languageCode],
      ),
    );

    print(
      "Translation check for $languageCode: found ${count ?? 0} heritage sites",
    );

    // Check file system directly for language files
    try {
      final manifestContent = await rootBundle.loadString('AssetManifest.json');
      final Map<String, dynamic> manifest = json.decode(manifestContent);

      // Updated to account for the new path structure with site types
      final heritageSiteFiles =
          manifest.keys
              .where(
                (k) =>
                    k.contains('heritageSites/') ||
                    (k.contains('assets/data/') &&
                        (k.contains('/temples/') ||
                            k.contains('/mosques/') ||
                            k.contains('/churches/') ||
                            k.contains('/forts/') ||
                            k.contains('/palaces/'))),
              )
              .where((k) => k.endsWith('/$languageCode.json'))
              .toList();

      print(
        "File system check: found ${heritageSiteFiles.length} heritage site files for $languageCode",
      );
      print("Example files: ${heritageSiteFiles.take(3).join(', ')}");

      // Consider translations exist if we have files but no DB entries
      if (heritageSiteFiles.isNotEmpty && (count == null || count == 0)) {
        return true;
      }
    } catch (e) {
      print("Error checking manifest: $e");
    }

    return count != null && count > 0;
  }

  Future<List<HeritageSite>> getNearbyHeritageSites(
    double lat,
    double lon,
    double radiusInKm, {
    String? languageCode,
  }) async {
    final db = await database;
    final lang = languageCode ?? await getCurrentLanguageCode();

    print("🔍 Looking for heritage sites in language: $lang");

    final heritageSites = await db.query(
      'heritage_sites',
      where: 'language_code = ?',
      whereArgs: [lang],
    );

    print("🔍 Total heritage sites found in database: ${heritageSites.length}");

    if (heritageSites.isEmpty && lang != DEFAULT_LANGUAGE) {
      print(
        "🔍 No heritageSites found in $lang, falling back to ${DEFAULT_LANGUAGE}",
      );
      return getNearbyHeritageSites(
        lat,
        lon,
        radiusInKm,
        languageCode: DEFAULT_LANGUAGE,
      );
    }

    final nearbyHeritageSites =
        heritageSites.map((data) => _createSiteFromData(data)).where((
          heritageSite,
        ) {
          final distanceInKm = _locationService.calculateDistance(
            lat,
            lon,
            heritageSite.location.latitude,
            heritageSite.location.longitude,
          );
          return distanceInKm <= radiusInKm;
        }).toList();

    // Sort by distance
    nearbyHeritageSites.sort((a, b) {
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

    print("✅ Found ${nearbyHeritageSites.length} heritageSites within radius");
    return nearbyHeritageSites;
  }

  Future<HeritageSite?> getHeritageSite(
    String id, {
    String? languageCode,
  }) async {
    // First try the database
    final db = await database;
    final lang = languageCode ?? await getCurrentLanguageCode();

    final heritageSites = await db.query(
      'heritage_sites',
      where: 'id = ? AND language_code = ?',
      whereArgs: [id, lang],
    );

    // If no heritageSite found in the requested language, try to fall back to the default language
    if (heritageSites.isEmpty && lang != DEFAULT_LANGUAGE) {
      print(
        "Heritage site not found in $lang, falling back to ${DEFAULT_LANGUAGE}",
      );
      return getHeritageSite(id, languageCode: DEFAULT_LANGUAGE);
    }

    if (heritageSites.isNotEmpty) {
      return _createSiteFromData(heritageSites.first);
    }

    // If not in database, try loading from assets using the new structure
    try {
      // Find which region/state this heritageSite belongs to
      final regions = await loadRegionalHeritageSiteData();
      for (final region in regions) {
        for (final state in region.states) {
          if (state.siteIds.contains(id)) {
            // Determine site type
            String? siteType = await _determineSiteType(id);
            siteType = siteType ?? 'temple'; // Default if can't determine

            // Construct path based on region/state/site-type structure
            final assetPath =
                'assets/data/${_capitalizeWithUnderscore(region.id)}/${state.id}/${_getPluralFormForSiteType(siteType)}/$id/$lang.json';

            print("Trying to load from asset path: $assetPath");

            try {
              final jsonData = await _safelyLoadJsonFile(assetPath);
              if (jsonData != null) {
                final heritageSite = HeritageSite.fromJson(jsonData);

                // Cache in database for future use
                await saveSite(heritageSite, lang);

                return heritageSite;
              }
            } catch (e) {
              print('Heritage site file not found at $assetPath: $e');

              // Try again with default language
              if (lang != DEFAULT_LANGUAGE) {
                final defaultPath =
                    'assets/data/${_capitalizeWithUnderscore(region.id)}/${state.id}/${_getPluralFormForSiteType(siteType)}/$id/${DEFAULT_LANGUAGE}.json';
                print("Trying default language at: $defaultPath");

                try {
                  final jsonData = await _safelyLoadJsonFile(defaultPath);
                  if (jsonData != null) {
                    final heritageSite = HeritageSite.fromJson(jsonData);

                    // Cache in database for future use
                    await saveSite(heritageSite, DEFAULT_LANGUAGE);

                    return heritageSite;
                  }
                } catch (e) {
                  print(
                    'Heritage site file not found for $id in default language: $e',
                  );
                }
              }
            }
          }
        }
      }
    } catch (e) {
      print('Error loading heritage site from assets: $e');
    }

    return null;
  }

  Future<Map<String, dynamic>?> _safelyLoadJsonFile(String path) async {
    try {
      final String jsonContent = await rootBundle.loadString(path);
      final jsonData = json.decode(jsonContent) as Map<String, dynamic>;

      // Set a default type if missing or null
      if (jsonData['type'] == null) {
        String inferredType = 'temple'; // Default type

        // Try to infer type from path
        if (path.contains('/churches/')) {
          inferredType = 'church';
        } else if (path.contains('/mosques/')) {
          inferredType = 'mosque';
        } else if (path.contains('/monuments/')) {
          inferredType = 'monument';
        }

        print('Adding inferred type "$inferredType" to JSON data from path');
        jsonData['type'] = inferredType;
      }

      return jsonData;
    } catch (e) {
      print('Error loading or parsing JSON from $path: $e');
      return null;
    }
  }

  // Helper method to convert region ID to proper directory name format
  String _capitalizeWithUnderscore(String input) {
    final parts = input.split('_');
    final capitalized = parts
        .map((part) => part[0].toUpperCase() + part.substring(1))
        .join('_');
    return capitalized;
  }

  Future<List<HeritageSite>> getAllHeritageSites({String? languageCode}) async {
    final db = await database;
    final lang = languageCode ?? await getCurrentLanguageCode();

    final heritageSites = await db.query(
      'heritage_sites',
      where: 'language_code = ?',
      whereArgs: [lang],
    );

    print("📚 Raw database records in $lang: ${heritageSites.length}");

    // If no heritageSites found in the requested language, fall back to the default language
    if (heritageSites.isEmpty && lang != DEFAULT_LANGUAGE) {
      print(
        "No heritageSites found in $lang, falling back to ${DEFAULT_LANGUAGE}",
      );
      return getAllHeritageSites(languageCode: DEFAULT_LANGUAGE);
    }

    return heritageSites.map((data) => _createSiteFromData(data)).toList();
  }

  // Load heritage site data from JSON assets and save to database
  // Load heritage site data from JSON assets and save to database
  Future<void> loadHeritageSiteDataFromAssets() async {
    try {
      final db = await database;
      final prefs = await SharedPreferences.getInstance();

      // Check if we've already loaded the data in this version
      final dataVersion = 2; // Increment this when you update your data structure
      final loadedVersion = prefs.getInt('heritage_data_version') ?? 0;
      final heritageSiteCount = Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM heritage_sites'),
      );

      // If we have sites and the version matches, don't reload
      if (heritageSiteCount != null &&
          heritageSiteCount > 0 &&
          loadedVersion == dataVersion) {
        print(
          'Heritage site data already loaded: $heritageSiteCount records (version $loadedVersion)',
        );
        return;
      }

      print(
        'Loading heritage site data from assets (current version: $loadedVersion, target: $dataVersion)',
      );

      // Ensure languages are loaded
      final langCount = Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM languages'),
      );

      if (langCount == null || langCount == 0) {
        print('Languages table empty, adding default languages');
        await _insertDefaultLanguages(db);
      } else {
        print('Languages already in database: $langCount');
      }

      // Clear existing heritage sites if we're upgrading versions
      if (loadedVersion < dataVersion &&
          heritageSiteCount != null &&
          heritageSiteCount > 0) {
        print(
          'Clearing old heritage site data (upgrading from version $loadedVersion to $dataVersion)',
        );
        await db.delete('heritage_sites');
      }

      // Get the asset manifest
      final manifestContent = await rootBundle.loadString('AssetManifest.json');
      final Map<String, dynamic> manifest = json.decode(manifestContent);

      // DEBUG: Print all data/* paths for analysis
      print('=== DEBUG: Checking asset paths ===');
      final assetPaths =
          manifest.keys.where((k) => k.startsWith('assets/data/')).toList();
      print('Found ${assetPaths.length} assets/data/* paths in manifest');
      print('First 10 asset paths:');
      for (int i = 0; i < min(10, assetPaths.length); i++) {
        print('  - ${assetPaths[i]}');
      }

      // Check for site type directories
      final templeFiles =
          assetPaths.where((p) => p.contains('/temples/')).toList();
      final mosqueFiles =
          assetPaths.where((p) => p.contains('/mosques/')).toList();
      final churchFiles =
          assetPaths.where((p) => p.contains('/churches/')).toList();
      final monumentFiles =
          assetPaths.where((p) => p.contains('/monuments/')).toList();
      print(
        'Found ${templeFiles.length} temple files, ${mosqueFiles.length} mosque files, ${churchFiles.length} church files, ${monumentFiles.length} monument files',
      );

      // Check for any JSON files
      final jsonFiles = assetPaths.where((p) => p.endsWith('.json')).toList();
      print('Found ${jsonFiles.length} JSON files');
      if (jsonFiles.isNotEmpty) {
        print('Sample JSON paths:');
        for (int i = 0; i < min(5, jsonFiles.length); i++) {
          print('  - ${jsonFiles[i]}');
        }
      }
      print('=== END DEBUG ===');

      // Load the regional heritageSite data to get all heritageSite IDs by region/state
      print('Loading regions and states structure...');
      final regions = await loadRegionalHeritageSiteData();

      // Debug regions
      print('Loaded ${regions.length} regions');
      for (final region in regions) {
        print(
          'Region: ${region.name} with ${region.states.length} states and ${region.states.fold<int>(0, (sum, state) => sum + state.siteIds.length)} total sites',
        );
      }

      int fileCount = 0;
      int loadedCount = 0;

      // Directly look for JSON files in the asset manifest
      // This approach bypasses the region/state logic in case that's failing
      if (jsonFiles.isNotEmpty &&
          regions.any((r) => r.states.any((s) => s.siteIds.isEmpty))) {
        print(
          "Attempting direct file loading since region structure might be incomplete",
        );

        // Find pattern like: assets/data/South_India/tamil_nadu/temples/{site_id}/eng_Latn.json
        for (final jsonPath in jsonFiles) {
          try {
            final pathParts = jsonPath.split('/');

            // We need at least 7 parts for the expected structure
            if (pathParts.length >= 7 &&
                pathParts[0] == 'assets' &&
                pathParts[1] == 'data') {
              final regionId =
                  pathParts[2].toLowerCase(); // South_India -> south_india
              final stateId = pathParts[3]; // tamil_nadu

              // Check if this is a site type directory and ends with a language code
              final possibleSiteType = pathParts[4];
              final siteTypesPattern = RegExp(
                r'(temples|mosques|churches|forts|palaces)$',
              );

              if (siteTypesPattern.hasMatch(possibleSiteType)) {
                // Special handling for "churches"
                final siteType =
                    possibleSiteType == 'churches'
                        ? 'church'
                        : possibleSiteType.substring(
                          0,
                          possibleSiteType.length - 1,
                        );

                final siteId = pathParts[5];

                // The last part should be {language}.json
                final languagePart = pathParts[pathParts.length - 1];
                if (languagePart.endsWith('.json')) {
                  final languageCode = languagePart.substring(
                    0,
                    languagePart.length - 5,
                  );

                  // Only process if this is a valid language code
                  if (Language.allCodes.contains(languageCode)) {
                    print(
                      "Found valid file: $jsonPath for site $siteId ($siteType) in $languageCode",
                    );

                    try {
                      final jsonData = await _safelyLoadJsonFile(jsonPath);
                      if (jsonData != null) {
                        // Create heritage site with validated JSON
                        if (jsonData['type'] == null) {
                          jsonData['type'] = siteType;
                        }

                        final heritageSite = HeritageSite.fromJson(jsonData);

                        // Save to database
                        await saveSite(heritageSite, languageCode);
                        loadedCount++;
                        print(
                          "Saved site ${heritageSite.name} ($siteId) in $languageCode",
                        );
                      }
                    } catch (e) {
                      print("Error loading $jsonPath: $e");
                    }
                  }
                }
              }
            }
          } catch (e) {
            print("Error processing $jsonPath: $e");
          }

          fileCount++;
        }

        print(
          "Direct loading complete: processed $fileCount files, loaded $loadedCount sites",
        );
      } else {
        // Traditional loading using region/state structure
        print("Using region/state structure to load files");

        for (final region in regions) {
          for (final state in region.states) {
            print('Processing state: ${state.name} in ${region.name}');

            // Process each site type
            final siteTypes = ['temple', 'mosque', 'church', 'monument'];

            for (final siteType in siteTypes) {
              // For all site IDs in this state
              final siteIds = state.siteIds;

              if (siteIds.isEmpty) {
                print('No sites found in ${state.name}');
                continue;
              }

              print('Found ${siteIds.length} sites in ${state.name}');

              for (final siteId in siteIds) {
                // Try to load this site type
                final possibleSiteType = siteType;
                print(
                  'Processing site: $siteId ($possibleSiteType) in ${state.name}, ${region.name}',
                );

                // Get all available languages for this heritageSite
                for (final languageCode in Language.allCodes) {
                  final assetPath =
                      'assets/data/${_capitalizeWithUnderscore(region.id)}/${state.id}/${_getPluralFormForSiteType(possibleSiteType)}/$siteId/$languageCode.json';

                  fileCount++;
                  try {
                    // Check if this path exists in the manifest
                    if (!manifest.containsKey(assetPath)) {
                      // Try alternate path format
                      final alternatePath =
                          'assets/data/${region.id}/${state.id}/${_getPluralFormForSiteType(possibleSiteType)}/$siteId/$languageCode.json';
                      if (!manifest.containsKey(alternatePath)) {
                        // Skip if file doesn't exist in either format
                        continue;
                      } else {
                        print("Found file with alternate path: $alternatePath");
                      }
                    }

                    final jsonData = await _safelyLoadJsonFile(assetPath);
                    if (jsonData != null) {
                      print(
                        'Loaded heritageSite data for $siteId in $languageCode',
                      );

                      // Ensure type field is set
                      if (jsonData['type'] == null) {
                        jsonData['type'] = possibleSiteType;
                      }

                      final heritageSite = HeritageSite.fromJson(jsonData);

                      // Make sure the site type is set
                      if (heritageSite.type != possibleSiteType) {
                        print(
                          'Warning: Site type mismatch for $siteId. Path says $possibleSiteType but data says ${heritageSite.type}',
                        );
                      }

                      // Save to database
                      await saveSite(heritageSite, languageCode);
                      print(
                        'Saved heritageSite: ${heritageSite.name} in $languageCode',
                      );
                      loadedCount++;
                    }
                  } catch (e) {
                    // Skip languages without files
                    print('Error loading $assetPath: $e');
                  }
                }
              }
            }
          }
        }
      }

      print(
        'Processed $fileCount potential files, loaded $loadedCount heritage sites',
      );

      // Verify database content after loading
      final newCount = Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM heritage_sites'),
      );
      print('Heritage sites in database after loading: $newCount');

      // Check language counts
      for (final languageCode in Language.allCodes) {
        final langCount = Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM heritage_sites WHERE language_code = ?',
            [languageCode],
          ),
        );
        print('Sites in $languageCode: ${langCount ?? 0}');
      }

      // Save the current data version after successful loading
      await prefs.setInt('heritage_data_version', dataVersion);
      print('Heritage data loading complete, version set to $dataVersion');
    } catch (e) {
      print('Top-level error in loadHeritageSiteDataFromAssets: $e');
    }
  }

  // Load the heritage site list and organize by regions/states
  Future<List<Region>> loadRegionalHeritageSiteData({
    String? languageCode,
    String? siteType,
  }) async {
    // Get all regions with empty heritage site lists
    final regions = Region.getAllRegions();

    try {
      // Load the mapping of heritage sites to their regions/states
      final manifestContent = await rootBundle.loadString('AssetManifest.json');
      final Map<String, dynamic> manifest = json.decode(manifestContent);

      print(
        "Loading heritage sites from manifest with ${manifest.keys.length} keys",
      );

      // Look for directory patterns in the manifest that match our structure
      for (final assetPath in manifest.keys) {
        // Example pattern: assets/data/South_India/tamil_nadu/temples/{site_id}/
        if (assetPath.contains('assets/data/') &&
            assetPath.contains('_India/')) {
          // Extract site data
          final pathParts = assetPath.split('/');

          if (pathParts.length >= 6) {
            final regionId =
                pathParts[2]
                    .toLowerCase(); // Convert South_India -> south_india
            final stateId = pathParts[3]; // tamil_nadu

            // Check if the next part is a site type
            final possibleSiteType = pathParts[4];

            // Detect if this is a site type directory (ends with 's')
            bool isSiteTypeDir =
                possibleSiteType == 'temples' ||
                possibleSiteType == 'mosques' ||
                possibleSiteType == 'churches' ||
                possibleSiteType == 'monuments';

            if (isSiteTypeDir && pathParts.length >= 7) {
              // Extract the site type without 's' at the end, with special handling for 'churches'
              final siteTypeFromPath =
                  possibleSiteType == 'churches'
                      ? 'church'
                      : possibleSiteType.substring(
                        0,
                        possibleSiteType.length - 1,
                      );
              final siteId = pathParts[5]; // site_id

              // Skip if a specific site type was requested and this doesn't match
              if (siteType != null && siteTypeFromPath != siteType) {
                continue;
              }

              // Find the region and state and add the site
              for (final region in regions) {
                if (region.id.toLowerCase() == regionId.toLowerCase()) {
                  final state = region.getStateById(stateId);
                  if (state != null) {
                    // Add the site to the state
                    state.addSiteId(siteId);

                    // Note: In the future, we might want to add a method to store site types
                    // state.addSiteWithType(siteId, siteTypeFromPath);
                  }
                  break;
                }
              }
            }
          }
        }
      }

      // Print counts for debugging
      int totalSites = 0;
      for (final region in regions) {
        int regionSites = 0;
        print("Region: ${region.name}");
        for (final state in region.states) {
          print("  State: ${state.name} - ${state.siteIds.length} sites");

          // We don't have type counts in state, so just print the total
          print("    Total sites: ${state.siteIds.length}");

          regionSites += state.siteIds.length;
        }
        print("  Total in ${region.name}: $regionSites sites");
        totalSites += regionSites;
      }
      print("Grand total: $totalSites sites found in assets");

      return regions;
    } catch (e) {
      print('Error loading regional heritage site data: $e');
      return regions; // Return empty regions on error
    }
  }

  // Add this method to check if we need to reload data
  Future<bool> needsDataReload() async {
    final db = await database;
    final prefs = await SharedPreferences.getInstance();

    // Check if we've already loaded the data in this version
    final dataVersion = 2; // Same as in loadHeritageSiteDataFromAssets
    final loadedVersion = prefs.getInt('heritage_data_version') ?? 0;
    final siteCount = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM heritage_sites'),
    );

    return siteCount == null || siteCount == 0 || loadedVersion < dataVersion;
  }

  // Get all heritage sites for a specific region
  Future<List<HeritageSite>> getSitesByRegion(
    String regionId, {
    String? languageCode,
    String? siteType,
  }) async {
    final lang = languageCode ?? await getCurrentLanguageCode();
    final sites = <HeritageSite>[];

    try {
      final regions = await loadRegionalHeritageSiteData();
      final region = regions.firstWhere((r) => r.id == regionId);

      for (final state in region.states) {
        final stateSites = await getSitesByState(
          state.id,
          languageCode: lang,
          siteType: siteType,
        );
        sites.addAll(stateSites);
      }

      return sites;
    } catch (e) {
      print('Error getting sites by region: $e');
      return [];
    }
  }

  // Get all heritage sites for a specific state
  Future<List<HeritageSite>> getSitesByState(
    String stateId, {
    String? languageCode,
    String? siteType,
  }) async {
    final lang = languageCode ?? await getCurrentLanguageCode();
    final sites = <HeritageSite>[];

    try {
      final regions = await loadRegionalHeritageSiteData();

      for (final region in regions) {
        final state = region.getStateById(stateId);
        if (state != null) {
          // Get all site IDs for this state
          final siteIds = state.siteIds;

          for (final siteId in siteIds) {
            final site = await getSite(siteId, languageCode: lang);
            if (site != null) {
              // Only add the site if it matches the type filter or no filter is specified
              if (siteType == null ||
                  siteType == 'all' ||
                  site.type == siteType) {
                sites.add(site);
              }
            }
          }
          break;
        }
      }

      return sites;
    } catch (e) {
      print('Error getting sites by state: $e');
      return [];
    }
  }

  // Get a heritage site by ID
  Future<HeritageSite?> getSite(String id, {String? languageCode}) async {
    return getHeritageSite(id, languageCode: languageCode);
  }

  // Get all sites from the database
  Future<List<HeritageSite>> getAllSites({
    String? languageCode,
    String? siteType,
  }) async {
    final db = await database;
    final lang = languageCode ?? await getCurrentLanguageCode();

    List<Map<String, dynamic>> sites;

    if (siteType != null && siteType != 'all') {
      // Filter by site type
      sites = await db.query(
        'heritage_sites',
        where: 'language_code = ? AND type = ?',
        whereArgs: [lang, siteType],
      );
    } else {
      // Get all sites
      sites = await db.query(
        'heritage_sites',
        where: 'language_code = ?',
        whereArgs: [lang],
      );
    }

    print("📚 Raw database records in $lang: ${sites.length}");

    // If no sites found in the requested language, fall back to the default language
    if (sites.isEmpty && lang != DEFAULT_LANGUAGE) {
      print("No sites found in $lang, falling back to ${DEFAULT_LANGUAGE}");
      return getAllSites(languageCode: DEFAULT_LANGUAGE, siteType: siteType);
    }

    return sites.map((data) => _createSiteFromData(data)).toList();
  }

  // Check if we have the new structure with site types
  Future<bool> _hasSiteTypesStructure() async {
    try {
      final manifestContent = await rootBundle.loadString('AssetManifest.json');
      final Map<String, dynamic> manifest = json.decode(manifestContent);

      // Look for any path that includes a site type folder
      for (final assetPath in manifest.keys) {
        if (assetPath.contains('/temples/') ||
            assetPath.contains('/mosques/') ||
            assetPath.contains('/churches/') ||
            assetPath.contains('/monuments/')) {
          return true;
        }
      }
      return false;
    } catch (e) {
      print('Error checking site types structure: $e');
      return false;
    }
  }

  Future<String?> _determineSiteType(String siteId) async {
    try {
      final manifestContent = await rootBundle.loadString('AssetManifest.json');
      final Map<String, dynamic> manifest = json.decode(manifestContent);

      // Look for paths that contain this site ID and a site type
      for (final assetPath in manifest.keys) {
        if (assetPath.contains(siteId)) {
          if (assetPath.contains('/temples/')) return 'temple';
          if (assetPath.contains('/mosques/')) return 'mosque';
          if (assetPath.contains('/churches/')) return 'church';
          if (assetPath.contains('/monuments/')) return 'monument';
        }
      }
      return null; // Can't determine
    } catch (e) {
      print('Error determining site type: $e');
      return null;
    }
  }

  String _getPluralFormForSiteType(String siteType) {
    if (siteType == 'church') return 'churches';
    return '${siteType}s'; // For temple, mosque, monument
  }

  // Get counts of sites by type for a region or state
  Future<Map<String, int>> getSiteTypeCounts({
    String? regionId,
    String? stateId,
    String? siteType,
  }) async {
    final db = await database;
    final lang = await getCurrentLanguageCode();

    // Initialize with zero counts for all types
    final Map<String, int> counts = {
      'all': 0,
      'temple': 0,
      'mosque': 0,
      'church': 0,
      'monument': 0,
    };

    try {
      List<Map<String, dynamic>> results;

      if (stateId != null) {
        // Get sites for specific state
        final sites = await getSitesByState(
          stateId,
          languageCode: lang,
          siteType: siteType,
        );
        // Count by type
        for (final site in sites) {
          counts[site.type] = (counts[site.type] ?? 0) + 1;
          counts['all'] = counts['all']! + 1;
        }
      } else if (regionId != null) {
        // Get sites for specific region
        final sites = await getSitesByRegion(
          regionId,
          languageCode: lang,
          siteType: siteType,
        );
        // Count by type
        for (final site in sites) {
          counts[site.type] = (counts[site.type] ?? 0) + 1;
          counts['all'] = counts['all']! + 1;
        }
      } else {
        if (siteType != null && siteType != 'all') {
          // When filtering by site type for all regions
          final sites = await getSitesByType(siteType, languageCode: lang);
          counts[siteType] = sites.length;
          counts['all'] = sites.length;
        } else {
          // Get all sites when no type filter
          results = await db.rawQuery(
            '''
        SELECT type, COUNT(*) as count
        FROM heritage_sites
        WHERE language_code = ?
        GROUP BY type
        ''',
            [lang],
          );

          // Process results
          for (final row in results) {
            final type = row['type'] as String;
            final count = row['count'] as int;
            counts[type] = count;
            counts['all'] = (counts['all'] ?? 0) + count;
          }
        }
      }

      return counts;
    } catch (e) {
      print('Error getting site type counts: $e');
      return counts;
    }
  }

  // Get sites by type (temple, mosque, church, etc.)
  Future<List<HeritageSite>> getSitesByType(
    String type, {
    String? languageCode,
  }) async {
    final db = await database;
    final lang = languageCode ?? await getCurrentLanguageCode();

    final sites = await db.query(
      'heritage_sites',
      where: 'type = ? AND language_code = ?',
      whereArgs: [type, lang],
    );

    if (sites.isEmpty && lang != DEFAULT_LANGUAGE) {
      return getSitesByType(type, languageCode: DEFAULT_LANGUAGE);
    }

    return sites.map((data) => _createSiteFromData(data)).toList();
  }

  // Convert database row to HeritageSite object
  HeritageSite _createSiteFromData(Map<String, dynamic> data) {
    final locationData = json.decode(data['location_data'] as String);
    final historyData = json.decode(data['history_data'] as String);
    final architectureData = json.decode(data['architecture_data'] as String);

    // Handle optional fields with null checks
    final deitiesData =
        data['deities_data'] != null
            ? json.decode(data['deities_data'] as String) as List
            : [];

    final saintsData =
        data['saints_data'] != null
            ? json.decode(data['saints_data'] as String) as List
            : [];

    final historicalFiguresData =
        data['historical_figures_data'] != null
            ? json.decode(data['historical_figures_data'] as String) as List
            : [];

    final visitingInfoData = json.decode(data['visiting_info_data'] as String);
    final significanceData = json.decode(data['significance_data'] as String);
    final festivalsData = json.decode(data['festivals_data'] as String) as List;
    final commonQueriesData =
        json.decode(data['common_queries_data'] as String) as List;

    return HeritageSite(
      id: data['id'],
      name: data['name'],
      type: data['type'] ?? 'temple',
      // Default for backward compatibility
      location: Location.fromJson(locationData),
      history: History.fromJson(historyData),
      architecture: Architecture.fromJson(architectureData),
      deities:
          deitiesData.isNotEmpty
              ? deitiesData.map((d) => Deity.fromJson(d)).toList()
              : [],
      saints:
          saintsData.isNotEmpty
              ? saintsData.map((s) => Saint.fromJson(s)).toList()
              : [],
      historicalFigures:
          historicalFiguresData.isNotEmpty
              ? historicalFiguresData
                  .map((h) => HistoricalFigure.fromJson(h))
                  .toList()
              : [],
      visitingInfo: VisitingInfo.fromJson(visitingInfoData),
      significance: Significance.fromJson(significanceData),
      festivals: festivalsData.map((f) => Festival.fromJson(f)).toList(),
      commonQueries:
          commonQueriesData.map((q) => CommonQuery.fromJson(q)).toList(),
    );
  }

  Future<void> saveSite(HeritageSite site, String languageCode) async {
    final db = await database;
    await db.insert('heritage_sites', {
      'id': site.id,
      'language_code': languageCode,
      'type': site.type,
      'name': site.name,
      'location_data': json.encode(site.location.toJson()),
      'history_data': json.encode(site.history.toJson()),
      'architecture_data': json.encode(site.architecture.toJson()),
      'deities_data':
          site.deities.isNotEmpty
              ? json.encode(site.deities.map((d) => d.toJson()).toList())
              : null,
      'saints_data':
          site.saints.isNotEmpty
              ? json.encode(site.saints.map((s) => s.toJson()).toList())
              : null,
      'historical_figures_data':
          site.historicalFigures.isNotEmpty
              ? json.encode(
                site.historicalFigures.map((h) => h.toJson()).toList(),
              )
              : null,
      'visiting_info_data': json.encode(site.visitingInfo.toJson()),
      'significance_data': json.encode(site.significance.toJson()),
      'festivals_data': json.encode(
        site.festivals.map((f) => f.toJson()).toList(),
      ),
      'common_queries_data': json.encode(
        site.commonQueries.map((q) => q.toJson()).toList(),
      ),
      'last_updated': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // Add this method to HeritageSiteService
  Future<int?> countTotalSites() async {
    try {
      final db = await database;
      final count = Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM heritage_sites'),
      );
      return count;
    } catch (e) {
      print('Error counting sites: $e');
      return 0;
    }
  }

  // Methods for handling search results caching
  void cacheSearchResults(List<HeritageSite> results) {
    _cachedSearchResults = List.from(results);
  }

  List<HeritageSite> getCachedSearchResults() {
    return _cachedSearchResults;
  }

  bool hasCachedResults() {
    return _cachedSearchResults.isNotEmpty;
  }

  void clearSearchCache() {
    _cachedSearchResults = [];
  }

  // Add this method to HeritageSiteService class
  Future<bool> isDataAlreadyLoaded() async {
    try {
      final db = await database;
      final prefs = await SharedPreferences.getInstance();

      // Define the current data version (must match loadHeritageSiteDataFromAssets)
      final dataVersion = 2;
      final loadedVersion = prefs.getInt('heritage_data_version') ?? 0;

      // Check for site data
      final siteCount = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM heritage_sites')
      );

      // Data is considered loaded if we have sites and versions match
      final isLoaded = (siteCount != null && siteCount > 0 && loadedVersion == dataVersion);

      print('Heritage data check: ${isLoaded ? "LOADED" : "NOT LOADED"} '
          '(count: ${siteCount ?? 0}, version: $loadedVersion/$dataVersion)');

      return isLoaded;
    } catch (e) {
      print('Error checking if data is loaded: $e');
      return false; // On error, assume data is not loaded
    }
  }
}
