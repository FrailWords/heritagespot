import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:path/path.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../models/language.dart';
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
  String _lastSearchQuery = '';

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

    if (temples.isEmpty) return null;

    return _createTempleFromData(temples.first);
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

  Future<List<Temple>> searchTemples(
    String query, {
    String? languageCode,
  }) async {
    final db = await database;
    final lang = languageCode ?? await getCurrentLanguageCode();

    final temples = await db.query(
      'temples',
      where: 'language_code = ?',
      whereArgs: [lang],
    );

    // If no temples found in the requested language, fall back to the default language
    if (temples.isEmpty && lang != DEFAULT_LANGUAGE) {
      print(
        "No temples found in $lang for search, falling back to ${DEFAULT_LANGUAGE}",
      );
      return searchTemples(query, languageCode: DEFAULT_LANGUAGE);
    }

    // Normalize the query according to language script
    final normalizedQuery = _normalizeTextForSearch(
      query.toLowerCase().trim(),
      lang,
    );

    return temples.map((data) => _createTempleFromData(data)).where((temple) {
      // Create a searchable text combining all relevant fields
      final searchableText = _createSearchableText(temple, lang);

      // For exact matches
      if (searchableText.contains(normalizedQuery)) {
        return true;
      }

      // For phonetic/approximate matches (if query is 3+ characters)
      if (normalizedQuery.length >= 3) {
        return _hasApproximateMatch(searchableText, normalizedQuery, lang);
      }

      return false;
    }).toList();
  }

  // Helper method to normalize text based on language
  String _normalizeTextForSearch(String text, String languageCode) {
    // Remove diacritics/accents for Latin script
    if (languageCode.endsWith('_Latn')) {
      return _removeDiacritics(text);
    }

    // Normalize Devanagari nuktas and other marks
    if (languageCode.endsWith('_Deva')) {
      // Basic Devanagari normalization
      return text.replaceAll('\u093c', ''); // Remove nukta
    }

    return text;
  }

  // Helper method to remove diacritics from Latin text
  String _removeDiacritics(String text) {
    // Simple diacritic mapping for Latin script
    const diacritics = {
      'à': 'a',
      'á': 'a',
      'â': 'a',
      'ã': 'a',
      'ä': 'a',
      'å': 'a',
      'è': 'e',
      'é': 'e',
      'ê': 'e',
      'ë': 'e',
      'ì': 'i',
      'í': 'i',
      'î': 'i',
      'ï': 'i',
      'ò': 'o',
      'ó': 'o',
      'ô': 'o',
      'õ': 'o',
      'ö': 'o',
      'ù': 'u',
      'ú': 'u',
      'û': 'u',
      'ü': 'u',
      'ñ': 'n',
      'ç': 'c',
    };

    return text.split('').map((char) => diacritics[char] ?? char).join('');
  }

  // Create searchable text with language-specific considerations
  String _createSearchableText(Temple temple, String languageCode) {
    final searchFields = [
      temple.id,
      temple.name,
      temple.brief,
      temple.location.address,
      temple.history.origin,
      ...temple.history.mythology,
      temple.architecture.style,
      ...temple.deities.map((d) => d.name),
      ...temple.deities.map((d) => d.description),
      temple.significance.religious,
      temple.significance.architectural,
      temple.significance.cultural,
      ...temple.significance.specialFeatures,
    ];

    // Join all fields and normalize for the specific language
    return _normalizeTextForSearch(
      searchFields.join(' ').toLowerCase(),
      languageCode,
    );
  }

  // Check for approximate/fuzzy matches
  bool _hasApproximateMatch(String text, String query, String languageCode) {
    // Simple approximate matching - check if any words start with the query
    final words = text.split(' ');
    for (final word in words) {
      if (word.startsWith(query)) {
        return true;
      }
    }

    // For languages with different scripts, you might implement
    // more advanced phonetic matching algorithms here

    return false;
  }

  // Load temple data from JSON assets and save to database
  Future<void> loadTempleDataFromAssets() async {
    try {
      final db = await database;

      print("Checking if data is already loaded");
      // Use a simple query outside any transaction
      final count = Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM languages'),
      );

      if (count != null && count > 0) {
        print('Languages already in database: $count');
      } else {
        print('Languages table empty, adding default languages');
        // Insert languages one by one, not in transaction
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

      // Now load temple data without nested transactions
      final templeCount = Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM temples'),
      );

      if (templeCount != null && templeCount > 0) {
        print('Temple data already loaded');
        return;
      }

      print('Loading temple list');
      final String templeListJson = await rootBundle.loadString(
        'assets/data/temple_list.json',
      );
      final List<dynamic> templeList = json.decode(templeListJson);
      print('Found ${templeList.length} temples in list');

      // Add to the beginning of the method
      print("Checking if temple data exists by language");
      final languageCoverage = await getTranslationCoverageReport();
      print("Current translation coverage: $languageCoverage");

      // When processing temple files, try all language files
      for (var templeInfo in templeList) {
        try {
          final String templeId = templeInfo['id'];
          print('Processing temple: $templeId');

          // Get all available languages for this temple explicitly
          print("Checking languages for temple $templeId");
          for (final languageCode in Language.allCodes) {
            final assetPath =
                'assets/data/temples/$templeId/$languageCode.json';
            try {
              // Try loading directly by path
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
        } catch (e) {
          print('Error processing temple: $e');
        }
      }
    } catch (e) {
      print('Top-level error in loadTempleDataFromAssets: $e');
    }
  }

  // Check which language files are available for a temple
  Future<List<String>> _getAvailableLanguagesForTemple(String templeId) async {
    final List<String> availableLanguages = [];
    print('DEBUG: Checking languages for temple $templeId');

    try {
      final languages = await getLanguages();
      print('DEBUG: Got ${languages.length} languages to check');

      for (final language in languages) {
        final assetPath = 'assets/data/temples/$templeId/${language.code}.json';
        print('DEBUG: Checking path: $assetPath');

        try {
          final asset = await rootBundle.load(assetPath);
          print('DEBUG: Asset exists with ${asset.lengthInBytes} bytes');
          availableLanguages.add(language.code);
          print('Found language ${language.code} for temple $templeId');
        } catch (e) {
          print('DEBUG: Failed to load $assetPath: $e');
          print('No data for ${language.code} for temple $templeId');
        }
      }

      print('DEBUG: Found ${availableLanguages.length} languages for temple');
    } catch (e) {
      print('ERROR in _getAvailableLanguagesForTemple: $e');
      print(StackTrace.current);
    }

    if (availableLanguages.isEmpty) {
      print('DEBUG: No languages found, adding default');
      availableLanguages.add(DEFAULT_LANGUAGE);
    }

    return availableLanguages;
  }

  // Helper function to get the minimum of two integers
  int min(int a, int b) {
    return a < b ? a : b;
  }

  // Update language status (active/inactive)
  Future<void> updateLanguageStatus(String languageCode, bool isActive) async {
    final db = await database;
    await db.update(
      'languages',
      {'is_active': isActive ? 1 : 0},
      where: 'code = ?',
      whereArgs: [languageCode],
    );
  }

  // Clear all temple data for a specific language (useful for updates)
  Future<void> clearLanguageData(String languageCode) async {
    if (languageCode == DEFAULT_LANGUAGE) {
      throw Exception('Cannot clear data for the default language');
    }

    final db = await database;
    await db.delete(
      'temples',
      where: 'language_code = ?',
      whereArgs: [languageCode],
    );
  }

  // Get list of temples that have translations in a specific language
  Future<List<String>> getTempleIdsWithTranslation(String languageCode) async {
    final db = await database;
    final results = await db.query(
      'temples',
      columns: ['id'],
      where: 'language_code = ?',
      whereArgs: [languageCode],
      distinct: true,
    );

    return results.map((row) => row['id'] as String).toList();
  }

  // Get a report of translation coverage
  Future<Map<String, int>> getTranslationCoverageReport() async {
    final db = await database;
    final languages = await getLanguages();
    final Map<String, int> coverage = {};

    // Get total number of temples
    final totalTemples =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(DISTINCT id) FROM temples WHERE language_code = ?',
            [DEFAULT_LANGUAGE],
          ),
        ) ??
        0;

    // Get count for each language
    for (final language in languages) {
      final count =
          Sqflite.firstIntValue(
            await db.rawQuery(
              'SELECT COUNT(DISTINCT id) FROM temples WHERE language_code = ?',
              [language.code],
            ),
          ) ??
          0;

      coverage[language.code] = count;
    }

    return coverage;
  }

  // Method to get search suggestions based on temple attributes
  Future<List<String>> getSearchSuggestions(
    String query, {
    String? languageCode,
  }) async {
    if (query.length < 3) return [];

    final db = await database;
    final lang = languageCode ?? await getCurrentLanguageCode();

    print('Getting suggestions for "$query" in language: $lang');

    // Get all temples in the requested language
    final temples = await db.query(
      'temples',
      where: 'language_code = ?',
      whereArgs: [lang],
    );

    // If no temples found in the requested language, fall back to default
    if (temples.isEmpty && lang != DEFAULT_LANGUAGE) {
      print(
        'No temples found in $lang for suggestions, falling back to ${DEFAULT_LANGUAGE}',
      );
      return getSearchSuggestions(query, languageCode: DEFAULT_LANGUAGE);
    }

    // Process temples and extract suggestions
    final normalizedQuery = _normalizeTextForSearch(
      query.toLowerCase().trim(),
      lang,
    );
    final Set<String> suggestions = {};

    // Load all temples and extract relevant fields for suggestions
    for (final temple in temples) {
      final templeObj = _createTempleFromData(temple);

      // Check temple name
      if (_containsQueryAsSubstring(templeObj.name, normalizedQuery)) {
        suggestions.add(templeObj.name);
      }

      // Check location address (city, state, etc.)
      if (_containsQueryAsSubstring(
        templeObj.location.address,
        normalizedQuery,
      )) {
        suggestions.add(templeObj.location.address);
      }

      // Check deity names
      for (final deity in templeObj.deities) {
        if (_containsQueryAsSubstring(deity.name, normalizedQuery)) {
          suggestions.add(deity.name);
        }
      }
    }

    // Sort and limit the suggestions
    final sortedSuggestions =
        suggestions.toList()..sort((a, b) {
          // Prioritize suggestions that start with the query
          final aStarts = a.toLowerCase().startsWith(normalizedQuery);
          final bStarts = b.toLowerCase().startsWith(normalizedQuery);

          if (aStarts && !bStarts) return -1;
          if (!aStarts && bStarts) return 1;

          // Then sort by length (shorter first)
          return a.length.compareTo(b.length);
        });

    // Limit to 3 suggestions
    return sortedSuggestions.take(3).toList();
  }

  // Helper method to check if text contains the query as a substring
  bool _containsQueryAsSubstring(String text, String query) {
    final normalizedText = _normalizeTextForSearch(text.toLowerCase(), '');
    return normalizedText.contains(query);
  }

  /// Cache search results and query for returning from temple details
  void cacheSearchResults(List<Temple> results, String query) {
    _cachedSearchResults = List.from(
      results,
    ); // Create a copy to avoid reference issues
    _lastSearchQuery = query;
  }

  /// Get cached search results
  List<Temple> getCachedSearchResults() {
    return _cachedSearchResults;
  }

  /// Get the last search query
  String getLastSearchQuery() {
    return _lastSearchQuery;
  }

  /// Check if we have cached results
  bool hasCachedResults() {
    return _cachedSearchResults.isNotEmpty;
  }

  /// Clear the search cache (for example, when changing language)
  void clearSearchCache() {
    _cachedSearchResults = [];
    _lastSearchQuery = '';
  }
}
