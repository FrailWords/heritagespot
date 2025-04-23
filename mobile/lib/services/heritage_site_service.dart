import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/heritage_site.dart';
import '../models/language.dart';
import '../models/region.dart'
    as app_region; // Import with alias to avoid conflict';
import 'location_service.dart';
import 'network_service.dart';
import 'supabase_service.dart';
import 'version_manager.dart';

class HeritageSiteService {
  final _locationService = LocationService();
  final _networkService = NetworkService();
  final _supabaseService = SupabaseService();

  // Cache directory
  Directory? _cacheDir;

  // Default language code
  static const String DEFAULT_LANGUAGE = 'eng_Latn';

  // Singleton instance
  static final HeritageSiteService _instance = HeritageSiteService._internal();

  factory HeritageSiteService() => _instance;

  HeritageSiteService._internal();

  List<HeritageSite> _cachedSearchResults = [];

  // Initialize cache directory
  Future<Directory> get cacheDirectory async {
    if (_cacheDir != null) return _cacheDir!;

    final appDir = await getApplicationDocumentsDirectory();
    _cacheDir = Directory('${appDir.path}/heritage_cache');

    if (!await _cacheDir!.exists()) {
      await _cacheDir!.create(recursive: true);
    }

    return _cacheDir!;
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
      // Check if we're online to get from Supabase
      final isConnected = await _networkService.isConnected();
      if (isConnected) {
        try {
          await _supabaseService.initialize();
          // Create a method in Supabase service to fetch languages
          // For now, we'll return default languages
        } catch (e) {
          debugPrint("Error fetching languages from Supabase: $e");
        }
      }

      // Return default languages if offline or error
      return Language.allCodes
          .map(
            (code) => Language(
              code: code,
              name: Language.getName(code),
              nativeName: Language.getNativeName(code),
            ),
          )
          .toList();
    } catch (e) {
      debugPrint("ERROR in getLanguages: $e");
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
    try {
      // If we're online, check with Supabase
      final isConnected = await _networkService.isConnected();
      if (isConnected) {
        try {
          await _supabaseService.initialize();
          return await _supabaseService.hasTranslationsForLanguage(
            languageCode,
          );
        } catch (e) {
          debugPrint("Error checking Supabase translations: $e");
        }
      }

      // If offline, check cache
      final cacheDir = await cacheDirectory;
      final cacheFile = File(
        '${cacheDir.path}/translations_$languageCode.json',
      );
      return await cacheFile.exists();
    } catch (e) {
      debugPrint("Error in hasTranslations: $e");
      return false;
    }
  }

  // Get nearby heritage sites
  Future<List<HeritageSite>> getNearbyHeritageSites(
    double lat,
    double lon,
    double radiusInKm, {
    String? languageCode,
  }) async {
    final lang = languageCode ?? await getCurrentLanguageCode();

    debugPrint("🔍 Looking for heritage sites in language: $lang");

    // Try to fetch sites from Supabase if online
    final isConnected = await _networkService.isConnected();
    if (isConnected) {
      try {
        await _supabaseService.initialize();

        final supabaseSites = await _supabaseService.getNearbyHeritageSites(
          lat,
          lon,
          radiusInKm,
          languageCode: lang,
        );

        // Convert to HeritageSite objects and cache them
        final sites = <HeritageSite>[];
        for (final siteData in supabaseSites) {
          final jsonData = siteData['data'] as Map<String, dynamic>;

          // Ensure the ID is set
          jsonData['id'] = siteData['id'];

          // Create site object and cache it
          final site = HeritageSite.fromJson(jsonData);
          await _cacheSite(site, lang);
          sites.add(site);
        }

        // Sort by distance
        sites.sort((a, b) {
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
          return distanceA.compareTo(distanceB);
        });

        return sites;
      } catch (e) {
        debugPrint("Error fetching nearby sites from Supabase: $e");
      }
    }

    // If offline or error, try to get from cache
    try {
      final sites = await _getNearbySitesFromCache(lat, lon, radiusInKm, lang);

      // If sites found in cache, return them
      if (sites.isNotEmpty) {
        return sites;
      }

      // If no sites in requested language, try with default language
      if (lang != DEFAULT_LANGUAGE) {
        debugPrint(
          "No sites found in $lang, falling back to $DEFAULT_LANGUAGE",
        );
        return getNearbyHeritageSites(
          lat,
          lon,
          radiusInKm,
          languageCode: DEFAULT_LANGUAGE,
        );
      }

      return [];
    } catch (e) {
      debugPrint("Error getting nearby sites from cache: $e");
      return [];
    }
  }

  // Get nearby sites from cache
  Future<List<HeritageSite>> _getNearbySitesFromCache(
    double lat,
    double lon,
    double radiusInKm,
    String languageCode,
  ) async {
    final cacheDir = await cacheDirectory;
    final sitesDir = Directory('${cacheDir.path}/sites');

    if (!await sitesDir.exists()) {
      return [];
    }

    final sites = <HeritageSite>[];

    // Read all site files in the cache
    await for (final entity in sitesDir.list(recursive: true)) {
      if (entity is File && entity.path.endsWith('_$languageCode.json')) {
        try {
          final content = await entity.readAsString();
          final jsonData = jsonDecode(content) as Map<String, dynamic>;
          final site = HeritageSite.fromJson(jsonData);

          // Calculate distance
          final distance = _locationService.calculateDistance(
            lat,
            lon,
            site.location.latitude,
            site.location.longitude,
          );

          // Add to list if within radius
          if (distance <= radiusInKm) {
            sites.add(site);
          }
        } catch (e) {
          debugPrint("Error reading cached site: $e");
        }
      }
    }

    // Sort by distance
    sites.sort((a, b) {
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
      return distanceA.compareTo(distanceB);
    });

    return sites;
  }

  // Get a heritage site by ID
  Future<HeritageSite?> getSite(String id, {String? languageCode}) async {
    final lang = languageCode ?? await getCurrentLanguageCode();

    // Multi-tiered approach:
    // 1. Try Supabase if online
    // 2. Try local cache
    // 3. Fall back to default language if needed

    // 1. Try Supabase if online
    final isConnected = await _networkService.isConnected();
    if (isConnected) {
      try {
        await _supabaseService.initialize();

        final siteData = await _supabaseService.getHeritageSite(
          id: id,
          languageCode: lang,
        );

        if (siteData != null) {
          final jsonData = siteData['data'] as Map<String, dynamic>;

          // Ensure ID is set
          if (!jsonData.containsKey('id')) {
            jsonData['id'] = siteData['id'];
          }

          // Ensure type is set
          if (!jsonData.containsKey('type')) {
            jsonData['type'] = siteData['type'] ?? 'temple';
          }

          // Create heritage site object
          final heritageSite = HeritageSite.fromJson(jsonData);

          // Cache for offline use
          await _cacheSite(heritageSite, lang);

          return heritageSite;
        }
      } catch (e) {
        debugPrint('Error fetching site from Supabase: $e');
      }
    }

    // 2. Try local cache
    try {
      final site = await _getSiteFromCache(id, lang);
      if (site != null) {
        return site;
      }
    } catch (e) {
      debugPrint('Error getting site from cache: $e');
    }

    // 3. Fall back to default language if needed
    if (lang != DEFAULT_LANGUAGE) {
      debugPrint("Site not found in $lang, falling back to $DEFAULT_LANGUAGE");
      return getSite(id, languageCode: DEFAULT_LANGUAGE);
    }

    return null;
  }

  // Get site from cache
  Future<HeritageSite?> _getSiteFromCache(
    String id,
    String languageCode,
  ) async {
    final cacheDir = await cacheDirectory;
    final siteFile = File('${cacheDir.path}/sites/${id}_$languageCode.json');

    if (await siteFile.exists()) {
      try {
        final content = await siteFile.readAsString();
        final jsonData = jsonDecode(content) as Map<String, dynamic>;
        return HeritageSite.fromJson(jsonData);
      } catch (e) {
        debugPrint('Error reading cached site: $e');
      }
    }

    return null;
  }

  // Cache a site for offline use
  Future<void> _cacheSite(HeritageSite site, String languageCode) async {
    final cacheDir = await cacheDirectory;
    final sitesDir = Directory('${cacheDir.path}/sites');

    if (!await sitesDir.exists()) {
      await sitesDir.create(recursive: true);
    }

    final siteFile = File('${sitesDir.path}/${site.id}_$languageCode.json');

    // Prepare JSON data
    final jsonData = _prepareSiteJson(site);

    // Write to file
    await siteFile.writeAsString(jsonEncode(jsonData));
  }

  // Prepare site data for JSON
  Map<String, dynamic> _prepareSiteJson(HeritageSite site) {
    return {
      'id': site.id,
      'name': site.name,
      'type': site.type,
      'location': {
        'latitude': site.location.latitude,
        'longitude': site.location.longitude,
        'elevation': site.location.elevation,
        'address': site.location.address,
        'directional_significance': site.location.directionalSignificance,
        'nearby_landmarks': site.location.nearbyLandmarks,
      },
      'history': {
        'origin': site.history.origin,
        'key_events':
            site.history.keyEvents
                .map(
                  (e) => {
                    'date': e.date,
                    'event': e.event,
                    'significance': e.significance,
                  },
                )
                .toList(),
        'mythology': site.history.mythology,
      },
      'architecture': {
        'style': site.architecture.style,
        'main_structures':
            site.architecture.mainStructures
                .map(
                  (s) => {
                    'name': s.name,
                    'description': s.description,
                    'significance': s.significance,
                    'features': s.features,
                  },
                )
                .toList(),
        'conservation_status': site.architecture.conservationStatus,
      },
      'deities':
          site.deities
              .map(
                (d) => {
                  'name': d.name,
                  'description': d.description,
                  'significance': d.significance,
                  'forms': d.forms,
                  'special_days': d.specialDays,
                },
              )
              .toList(),
      'saints':
          site.saints
              .map(
                (s) => {
                  'name': s.name,
                  'description': s.description,
                  'significance': s.significance,
                  'period': s.period,
                  'special_days': s.specialDays,
                },
              )
              .toList(),
      'historical_figures':
          site.historicalFigures
              .map(
                (h) => {
                  'name': h.name,
                  'title': h.title,
                  'period': h.period,
                  'description': h.description,
                  'significance': h.significance,
                },
              )
              .toList(),
      'visiting_info': {
        'timings': site.visitingInfo.timings,
        'dress_code': site.visitingInfo.dressCode,
        'guidelines': site.visitingInfo.guidelines,
        'accessibility': site.visitingInfo.accessibility,
      },
      'significance': {
        'religious': site.significance.religious,
        'architectural': site.significance.architectural,
        'cultural': site.significance.cultural,
        'historical': site.significance.historical,
        'archaeological': site.significance.archaeological,
        'educational': site.significance.educational,
        'special_features': site.significance.specialFeatures,
      },
      'festivals':
          site.festivals
              .map(
                (f) => {
                  'name': f.name,
                  'timing': f.timing,
                  'duration': f.duration,
                  'description': f.description,
                  'significance': f.significance,
                },
              )
              .toList(),
      'common_queries':
          site.commonQueries
              .map(
                (q) => {
                  'question': q.question,
                  'answer': q.answer,
                  'category': q.category,
                },
              )
              .toList(),
    };
  }

  // Load heritage site data from Supabase
  Future<void> loadHeritageSiteDataFromSupabase({
    String? languageCode,
    String? siteType,
    bool forceRefresh = false,
  }) async {
    try {
      // Check network connectivity
      final isConnected = await _networkService.isConnected();
      if (!isConnected) {
        debugPrint('Network not available, skipping Supabase data load');
        return;
      }

      debugPrint('Loading heritage site data from Supabase...');

      // Initialize Supabase
      await _supabaseService.initialize();

      // Check if we need to update
      if (!forceRefresh) {
        // Get current data version
        final currentVersion = await VersionManager.getCurrentDataVersion();

        // Check if we need to update
        final needsUpdate = await _supabaseService.isNewVersionAvailable(
          currentVersion,
        );

        if (!needsUpdate) {
          debugPrint('Data is already up to date (version: $currentVersion)');
          return;
        }
      }

      // Get the latest version from Supabase
      final latestVersion = await _supabaseService.getLatestVersion();
      debugPrint('Working with data version: $latestVersion');

      // Get languages to process
      final languagesToProcess =
          languageCode != null ? [languageCode] : Language.allCodes;

      // Process each requested language
      for (final langCode in languagesToProcess) {
        debugPrint('Loading heritage sites for language: $langCode');

        Map<String, dynamic>? queryParams;
        if (siteType != null && siteType != 'all') {
          queryParams = {'type': siteType};
        }

        // Get sites from Supabase
        final sites = await _supabaseService.getHeritageSites(
          languageCode: langCode,
          queryParams: queryParams,
        );

        debugPrint('Fetched ${sites.length} sites from Supabase for $langCode');

        // Save sites to cache
        for (final siteData in sites) {
          // Extract site data
          final id = siteData['id'] as String;
          final type = siteData['type'] as String?;
          final jsonData = siteData['data'] as Map<String, dynamic>;

          // Set ID and type if not in data
          if (!jsonData.containsKey('id')) {
            jsonData['id'] = id;
          }

          if (!jsonData.containsKey('type') && type != null) {
            jsonData['type'] = type;
          }

          // Create heritage site object
          final heritageSite = HeritageSite.fromJson(jsonData);

          // Cache site
          await _cacheSite(heritageSite, langCode);

          debugPrint('Saved site: ${heritageSite.name} in $langCode');
        }
      }

      // Load regions and states data
      await loadRegionsAndStates();

      // Update the data version
      await VersionManager.setCurrentDataVersion(latestVersion);

      debugPrint(
        'Heritage data loading complete, version set to $latestVersion',
      );
    } catch (e) {
      debugPrint('Error in loadHeritageSiteDataFromSupabase: $e');
      rethrow;
    }
  }

  // Load regions and states from Supabase
  Future<void> loadRegionsAndStates() async {
    try {
      debugPrint('Loading regions and states from Supabase...');

      await _supabaseService.initialize();
      final cacheDir = await cacheDirectory;

      // Create directories
      final regionsDir = Directory('${cacheDir.path}/regions');
      final statesDir = Directory('${cacheDir.path}/states');

      if (!await regionsDir.exists()) {
        await regionsDir.create(recursive: true);
      }

      if (!await statesDir.exists()) {
        await statesDir.create(recursive: true);
      }

      // Get all regions
      final regionRecords = await _supabaseService.getRegions();

      // Process each region
      for (final regionData in regionRecords) {
        final id = regionData['id'] as String;
        final name = regionData['name'] as String;
        final dataJson = regionData['data'] as Map<String, dynamic>;
        final version = regionData['version'] as int? ?? 1;

        // Save region to cache
        final regionFile = File('${regionsDir.path}/${id}.json');
        await regionFile.writeAsString(
          jsonEncode({
            'id': id,
            'name': name,
            'data': dataJson,
            'version': version,
          }),
        );

        debugPrint('Saved region: $name');

        // Get states for this region
        final stateRecords = await _supabaseService.getStates(id);

        // Process each state
        for (final stateData in stateRecords) {
          final stateId = stateData['id'] as String;
          final stateName = stateData['name'] as String;
          final stateDataJson = stateData['data'] as Map<String, dynamic>;
          final stateVersion = stateData['version'] as int? ?? 1;

          // Save state to cache
          final stateFile = File('${statesDir.path}/${stateId}.json');
          await stateFile.writeAsString(
            jsonEncode({
              'id': stateId,
              'name': stateName,
              'region_id': id,
              'data': stateDataJson,
              'version': stateVersion,
            }),
          );

          debugPrint('Saved state: $stateName in region: $name');
        }
      }

      debugPrint('Finished loading regions and states');
    } catch (e) {
      debugPrint('Error loading regions and states: $e');
      rethrow;
    }
  }

  // Get all heritage sites
  Future<List<HeritageSite>> getAllSites({
    String? languageCode,
    String? siteType,
  }) async {
    final lang = languageCode ?? await getCurrentLanguageCode();

    // Try to get sites from Supabase if online
    final isConnected = await _networkService.isConnected();
    if (isConnected) {
      try {
        await _supabaseService.initialize();

        Map<String, dynamic>? queryParams;
        if (siteType != null && siteType != 'all') {
          queryParams = {'type': siteType};
        }

        final sites = await _supabaseService.getHeritageSites(
          languageCode: lang,
          queryParams: queryParams,
        );

        final heritageSites = <HeritageSite>[];

        for (final siteData in sites) {
          final jsonData = siteData['data'] as Map<String, dynamic>;

          // Ensure ID and type are set
          if (!jsonData.containsKey('id')) {
            jsonData['id'] = siteData['id'];
          }

          if (!jsonData.containsKey('type') && siteData['type'] != null) {
            jsonData['type'] = siteData['type'];
          }

          final site = HeritageSite.fromJson(jsonData);

          // Cache site
          await _cacheSite(site, lang);

          heritageSites.add(site);
        }

        return heritageSites;
      } catch (e) {
        debugPrint('Error getting sites from Supabase: $e');
      }
    }

    // If offline or error, try to get from cache
    try {
      final sites = await _getAllSitesFromCache(lang, siteType);

      if (sites.isNotEmpty) {
        return sites;
      }

      // If no sites in requested language, try with default language
      if (lang != DEFAULT_LANGUAGE) {
        return getAllSites(languageCode: DEFAULT_LANGUAGE, siteType: siteType);
      }

      return [];
    } catch (e) {
      debugPrint('Error getting sites from cache: $e');
      return [];
    }
  }

  // Get all sites from cache
  Future<List<HeritageSite>> _getAllSitesFromCache(
    String languageCode,
    String? siteType,
  ) async {
    final cacheDir = await cacheDirectory;
    final sitesDir = Directory('${cacheDir.path}/sites');

    if (!await sitesDir.exists()) {
      return [];
    }

    final sites = <HeritageSite>[];

    await for (final entity in sitesDir.list()) {
      if (entity is File && entity.path.endsWith('_$languageCode.json')) {
        try {
          final content = await entity.readAsString();
          final jsonData = jsonDecode(content) as Map<String, dynamic>;
          final site = HeritageSite.fromJson(jsonData);

          // Filter by site type if specified
          if (siteType == null || siteType == 'all' || site.type == siteType) {
            sites.add(site);
          }
        } catch (e) {
          debugPrint('Error reading cached site: $e');
        }
      }
    }

    return sites;
  }

  // Load regional heritage site data
  Future<List<app_region.Region>> loadRegionalHeritageSiteData({
    String? languageCode,
    String? siteType,
  }) async {
    // Get all regions with empty heritage site lists
    final regions = app_region.Region.getAllRegions();
    final lang = languageCode ?? await getCurrentLanguageCode();

    try {
      final cacheDir = await cacheDirectory;
      final regionsDir = Directory('${cacheDir.path}/regions');
      final statesDir = Directory('${cacheDir.path}/states');

      bool useCache = await regionsDir.exists() && await statesDir.exists();
      final isConnected = await _networkService.isConnected();

      // If we have cache and we're offline, use cache directly
      if (useCache && !isConnected) {
        debugPrint('Using cached regions data (offline mode)');
        return _loadRegionsFromCache(regions, lang, siteType);
      }

      // If online, check if we need to update
      if (isConnected) {
        try {
          await _supabaseService.initialize();

          // Check if we have latest data
          final currentVersion = await VersionManager.getCurrentDataVersion();
          final needsUpdate = await _supabaseService.isNewVersionAvailable(
            currentVersion,
          );

          if (needsUpdate) {
            debugPrint('New regions data available, updating...');
            await loadRegionsAndStates();
          } else if (useCache) {
            debugPrint('Using cached regions data (up to date)');
            return _loadRegionsFromCache(regions, lang, siteType);
          }
        } catch (e) {
          debugPrint('Error checking for region updates: $e');
          if (useCache) {
            debugPrint('Falling back to cached regions data');
            return _loadRegionsFromCache(regions, lang, siteType);
          }
        }
      }

      // If we reached here, we need to load fresh data or cache doesn't exist
      for (final region in regions) {
        for (final state in region.states) {
          final sites = await getSitesByState(
            state.id,
            languageCode: lang,
            siteType: siteType,
          );

          // Add sites to state
          for (final site in sites) {
            state.addSiteWithType(site.id, site.type);
          }
        }
      }

      return regions;
    } catch (e) {
      debugPrint('Error loading regional heritage site data: $e');
      return regions; // Return empty regions on error
    }
  }

  // Helper method to load regions from cache
  Future<List<app_region.Region>> _loadRegionsFromCache(
    List<app_region.Region> regions,
    String languageCode,
    String? siteType,
  ) async {
    final cacheDir = await cacheDirectory;
    final regionsDir = Directory('${cacheDir.path}/regions');
    final statesDir = Directory('${cacheDir.path}/states');

    // Load regions from cache
    await for (final entity in regionsDir.list()) {
      if (entity is File && entity.path.endsWith('.json')) {
        try {
          final content = await entity.readAsString();
          final jsonData = jsonDecode(content) as Map<String, dynamic>;
          final regionId = jsonData['id'] as String;

          // Find region in our list
          final regionIndex = regions.indexWhere((r) => r.id == regionId);
          if (regionIndex >= 0) {
            final region = regions[regionIndex];

            // Load states for this region
            await for (final stateEntity in statesDir.list()) {
              if (stateEntity is File && stateEntity.path.endsWith('.json')) {
                try {
                  final stateContent = await stateEntity.readAsString();
                  final stateData =
                      jsonDecode(stateContent) as Map<String, dynamic>;

                  if (stateData['region_id'] == regionId) {
                    final stateId = stateData['id'] as String;

                    // Find state in region
                    final stateIndex = region.states.indexWhere(
                      (s) => s.id == stateId,
                    );
                    if (stateIndex >= 0) {
                      final state = region.states[stateIndex];

                      // Add site IDs directly from state data
                      final stateDataJson =
                          stateData['data'] as Map<String, dynamic>;
                      if (stateDataJson.containsKey('siteIds') &&
                          stateDataJson['siteIds'] is List) {
                        List<String> siteIds = List<String>.from(
                          stateDataJson['siteIds'],
                        );

                        // Add site types if available
                        if (stateDataJson.containsKey('siteTypes') &&
                            stateDataJson['siteTypes'] is Map) {
                          final siteTypes =
                              stateDataJson['siteTypes']
                                  as Map<String, dynamic>;

                          for (final siteId in siteIds) {
                            final type = siteTypes[siteId] ?? 'temple';
                            state.addSiteWithType(siteId, type);
                          }
                        } else {
                          // If no type info, just add the site IDs
                          for (final siteId in siteIds) {
                            state.addSiteId(siteId);
                          }
                        }
                      }
                    }
                  }
                } catch (e) {
                  debugPrint('Error loading state from cache: $e');
                }
              }
            }
          }
        } catch (e) {
          debugPrint('Error loading region from cache: $e');
        }
      }
    }

    return regions;
  }

  // Helper method to get sites by state directly from cache
  Future<List<HeritageSite>> _getSitesByStateFromCache(
    String stateId,
    String languageCode,
    String? siteType,
  ) async {
    final sites = <HeritageSite>[];
    final cacheDir = await cacheDirectory;
    final statesDir = Directory('${cacheDir.path}/states');
    final stateFile = File('${statesDir.path}/$stateId.json');

    if (await stateFile.exists()) {
      try {
        final stateContent = await stateFile.readAsString();
        final stateData = jsonDecode(stateContent) as Map<String, dynamic>;

        // Get site IDs from state data
        final stateDataJson = stateData['data'] as Map<String, dynamic>;
        List<String> siteIds = [];

        if (stateDataJson.containsKey('siteIds') &&
            stateDataJson['siteIds'] is List) {
          siteIds = List<String>.from(stateDataJson['siteIds']);
        }

        // Filter site IDs by type if needed
        if (siteType != null &&
            siteType != 'all' &&
            stateDataJson.containsKey('siteTypes')) {
          final siteTypes = stateDataJson['siteTypes'] as Map<String, dynamic>?;
          if (siteTypes != null) {
            siteIds = siteIds.where((id) => siteTypes[id] == siteType).toList();
          }
        }

        // Load each site from cache
        for (final siteId in siteIds) {
          final site = await _getSiteFromCache(siteId, languageCode);
          if (site != null) {
            sites.add(site);
          }
        }
      } catch (e) {
        debugPrint('Error loading sites by state from cache: $e');
      }
    }

    return sites;
  }

  // Get sites by region
  Future<List<HeritageSite>> getSitesByRegion(
    String regionId, {
    String? languageCode,
    String? siteType,
  }) async {
    final lang = languageCode ?? await getCurrentLanguageCode();
    final sites = <HeritageSite>[];

    try {
      // First check in Supabase if online
      final isConnected = await _networkService.isConnected();
      if (isConnected) {
        try {
          await _supabaseService.initialize();

          // Load regions and states
          await loadRegionsAndStates();

          // We need to first get all states for this region
          final cacheDir = await cacheDirectory;
          final statesDir = Directory('${cacheDir.path}/states');
          final stateIds = <String>[];

          if (await statesDir.exists()) {
            await for (final entity in statesDir.list()) {
              if (entity is File && entity.path.endsWith('.json')) {
                try {
                  final content = await entity.readAsString();
                  final jsonData = jsonDecode(content) as Map<String, dynamic>;

                  if (jsonData['region_id'] == regionId) {
                    stateIds.add(jsonData['id'] as String);
                  }
                } catch (e) {
                  debugPrint('Error reading state: $e');
                }
              }
            }
          }

          // Now get sites for each state
          for (final stateId in stateIds) {
            final stateSites = await getSitesByState(
              stateId,
              languageCode: lang,
              siteType: siteType,
            );

            sites.addAll(stateSites);
          }

          return sites;
        } catch (e) {
          debugPrint('Error getting sites by region from Supabase: $e');
        }
      }

      // If offline or error, try to get from cache using states
      final regions = await loadRegionalHeritageSiteData(
        languageCode: lang,
        siteType: siteType,
      );

      final region = regions.firstWhere(
        (r) => r.id == regionId,
        orElse: () => throw Exception('Region not found: $regionId'),
      );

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
      debugPrint('Error getting sites by region: $e');
      return [];
    }
  }

  // Get sites by state
  Future<List<HeritageSite>> getSitesByState(
    String stateId, {
    String? languageCode,
    String? siteType,
  }) async {
    final lang = languageCode ?? await getCurrentLanguageCode();
    final sites = <HeritageSite>[];

    try {
      // Load sites from state data
      final cacheDir = await cacheDirectory;
      final statesDir = Directory('${cacheDir.path}/states');
      final stateFile = File('${statesDir.path}/$stateId.json');

      if (await stateFile.exists()) {
        final stateContent = await stateFile.readAsString();
        final stateData = jsonDecode(stateContent) as Map<String, dynamic>;

        // Get site IDs from state data
        final stateDataJson = stateData['data'] as Map<String, dynamic>;
        List<String> siteIds = [];

        if (stateDataJson.containsKey('siteIds') &&
            stateDataJson['siteIds'] is List) {
          siteIds = List<String>.from(stateDataJson['siteIds']);
        }

        // Filter site IDs by type if needed
        if (siteType != null &&
            siteType != 'all' &&
            stateDataJson.containsKey('siteTypes')) {
          final siteTypes = stateDataJson['siteTypes'] as Map<String, dynamic>?;
          if (siteTypes != null) {
            siteIds = siteIds.where((id) => siteTypes[id] == siteType).toList();
          }
        }

        // Load each site
        for (final siteId in siteIds) {
          final site = await getSite(siteId, languageCode: lang);
          if (site != null) {
            sites.add(site);
          }
        }
      }

      return sites;
    } catch (e) {
      debugPrint('Error getting sites by state: $e');
      return [];
    }
  }

  // Search for heritage sites
  Future<List<HeritageSite>> searchHeritageSites(
    String query, {
    String? languageCode,
    String? siteType,
  }) async {
    final lang = languageCode ?? await getCurrentLanguageCode();

    // Try Supabase search if online
    final isConnected = await _networkService.isConnected();
    if (isConnected) {
      try {
        await _supabaseService.initialize();

        final searchResults = await _supabaseService.searchHeritageSites(
          query: query,
          languageCode: lang,
          siteType: siteType,
        );

        final sites = <HeritageSite>[];

        for (final siteData in searchResults) {
          final jsonData = siteData['data'] as Map<String, dynamic>;

          // Ensure ID and type are set
          if (!jsonData.containsKey('id')) {
            jsonData['id'] = siteData['id'];
          }

          if (!jsonData.containsKey('type') && siteData['type'] != null) {
            jsonData['type'] = siteData['type'];
          }

          final site = HeritageSite.fromJson(jsonData);

          // Cache site
          await _cacheSite(site, lang);

          sites.add(site);
        }

        // Cache these results for offline use
        cacheSearchResults(sites);

        return sites;
      } catch (e) {
        debugPrint('Error searching in Supabase: $e');
      }
    }

    // If offline or error, try local search in cached sites
    try {
      final sites = await _getAllSitesFromCache(lang, siteType);

      final searchResults =
          sites.where((site) {
            // Search in name and brief description
            return site.name.toLowerCase().contains(query.toLowerCase()) ||
                site.brief.toLowerCase().contains(query.toLowerCase());
          }).toList();

      // Cache these results
      cacheSearchResults(searchResults);

      return searchResults;
    } catch (e) {
      debugPrint('Error searching locally: $e');

      // If no results in requested language, try with default language
      if (lang != DEFAULT_LANGUAGE) {
        return searchHeritageSites(
          query,
          languageCode: DEFAULT_LANGUAGE,
          siteType: siteType,
        );
      }

      return [];
    }
  }

  Future<void> preloadEssentialData() async {
    try {
      debugPrint('Preloading essential app data...');
      final isDataLoaded = await isDataAlreadyLoaded();

      if (!isDataLoaded) {
        debugPrint('No cached data found. Loading from Supabase...');
        await loadHeritageSiteDataFromSupabase();

        // Make sure regions and states are loaded
        await loadRegionsAndStates();
      } else {
        debugPrint('Using cached data');
        // Check for updates in background
        _checkForUpdatesInBackground();

        // Even with cached data, ensure regions and states are loaded
        await loadRegionsAndStates();
      }

      debugPrint('Essential data preloading complete');
    } catch (e) {
      debugPrint('Error preloading essential data: $e');
    }
  }

  // Add this method for background updates
  Future<void> _checkForUpdatesInBackground() async {
    try {
      final needsUpdate = await needsDataUpdate();
      if (needsUpdate) {
        debugPrint('New data version available, updating in background');
        await loadHeritageSiteDataFromSupabase(forceRefresh: true);
      }
    } catch (e) {
      debugPrint('Error checking for updates: $e');
    }
  }

  // Get site type counts
  Future<Map<String, int>> getSiteTypeCounts({
    String? regionId,
    String? stateId,
    String? siteType,
  }) async {
    try {
      // First try the server function
      if (await _networkService.isConnected()) {
        try {
          final counts = await _supabaseService.getSiteTypeCounts(
            regionId: regionId,
            stateId: stateId,
            siteType: siteType,
          );
          return counts;
        } catch (e) {
          debugPrint(
            'Server-side count error (falling back to client-side): $e',
          );
          // Fall through to client-side implementation
        }
      }

      // Client-side implementation if server fails
      Map<String, int> counts = {
        'all': 0,
        'temple': 0,
        'mosque': 0,
        'church': 0,
        'monument': 0,
      };

      // Get the sites based on the provided filters
      List<HeritageSite> sites = [];

      if (stateId != null) {
        sites = await getSitesByState(stateId);
      } else if (regionId != null) {
        sites = await getSitesByRegion(regionId);
      } else {
        sites = await getAllSites();
      }

      // Count by type
      for (final site in sites) {
        counts['all'] = (counts['all'] ?? 0) + 1;
        counts[site.type] = (counts[site.type] ?? 0) + 1;
      }

      return counts;
    } catch (e) {
      debugPrint('Error calculating site type counts: $e');
      return {'all': 0, 'temple': 0, 'mosque': 0, 'church': 0, 'monument': 0};
    }
  }

  // Count total sites
  Future<int?> countTotalSites({String? languageCode}) async {
    try {
      final lang = languageCode ?? await getCurrentLanguageCode();
      final sites = await getAllSites(languageCode: lang);
      return sites.length;
    } catch (e) {
      debugPrint('Error counting sites: $e');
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

  // Check if data is already loaded
  Future<bool> isDataAlreadyLoaded() async {
    try {
      // Check if there are any sites cached
      final cacheDir = await cacheDirectory;
      final sitesDir = Directory('${cacheDir.path}/sites');

      if (!await sitesDir.exists()) {
        return false;
      }

      // Count number of site files
      int siteCount = 0;
      await for (final entity in sitesDir.list()) {
        if (entity is File && entity.path.endsWith('.json')) {
          siteCount++;
        }
      }

      // Check if regions and states are cached
      final regionsDir = Directory('${cacheDir.path}/regions');
      final statesDir = Directory('${cacheDir.path}/states');

      if (!await regionsDir.exists() || !await statesDir.exists()) {
        return false;
      }

      int regionCount = 0;
      await for (final entity in regionsDir.list()) {
        if (entity is File && entity.path.endsWith('.json')) {
          regionCount++;
        }
      }

      // Get the current version
      final currentVersion = await VersionManager.getCurrentDataVersion();

      debugPrint(
        'Data check: Sites=$siteCount, Regions=$regionCount, Version=$currentVersion',
      );

      // Consider data loaded if we have sites and regions
      return siteCount > 0 && regionCount > 0;
    } catch (e) {
      debugPrint('Error checking if data is loaded: $e');
      return false;
    }
  }

  // Check if update is needed
  Future<bool> needsDataUpdate() async {
    try {
      // Check if we're online
      final isConnected = await _networkService.isConnected();
      if (!isConnected) {
        return false; // Can't update if offline
      }

      // Get current local version
      final currentVersion = await VersionManager.getCurrentDataVersion();

      // Check if we need to update
      await _supabaseService.initialize();
      final needsUpdate = await _supabaseService.isNewVersionAvailable(
        currentVersion,
      );

      return needsUpdate;
    } catch (e) {
      debugPrint('Error checking for updates: $e');
      return false;
    }
  }
}
