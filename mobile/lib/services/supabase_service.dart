import 'dart:math' show sin, cos, sqrt, atan2, pi;

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/env_config.dart';

/// Service for interacting with Supabase backend
class SupabaseService {
  static final SupabaseService _instance = SupabaseService._internal();

  factory SupabaseService() => _instance;

  SupabaseService._internal();

  SupabaseClient? _client;
  bool _initialized = false;

  /// Initialize Supabase client
  Future<void> initialize() async {
    if (_initialized) return;

    try {
      await Supabase.initialize(
        url: EnvConfig.supabaseUrl,
        anonKey: EnvConfig.supabaseAnonKey,
        headers: {
          'Cache-Control': 'max-age=3600', // Cache responses for 1 hour
        },
      );
      _client = Supabase.instance.client;
      _initialized = true;
      debugPrint('Supabase initialized successfully');
    } catch (e) {
      debugPrint('Error initializing Supabase: $e');
      rethrow;
    }
  }

  /// Get Supabase client (throws if not initialized)
  SupabaseClient get client {
    if (!_initialized) {
      throw Exception('Supabase not initialized. Call initialize() first.');
    }
    return _client!;
  }

  /// Check if a new version of data is available
  Future<bool> isNewVersionAvailable(int currentVersion) async {
    try {
      final response =
          await client
              .from('versions')
              .select('version_number')
              .order('version_number', ascending: false)
              .limit(1)
              .single();

      final latestVersion = response['version_number'] as int;
      return latestVersion > currentVersion;
    } catch (e) {
      debugPrint('Error checking for new version: $e');
      return false;
    }
  }

  /// Get the latest data version number
  Future<int> getLatestVersion() async {
    try {
      final response =
          await client
              .from('versions')
              .select('version_number')
              .order('version_number', ascending: false)
              .limit(1)
              .single();

      return response['version_number'] as int;
    } catch (e) {
      debugPrint('Error getting latest version: $e');
      return 0; // Return 0 to indicate error
    }
  }

  /// Check if translations exist for a specific language
  Future<bool> hasTranslationsForLanguage(String languageCode) async {
    try {
      final response =
          await client
              .from('heritage_sites')
              .select('id')
              .eq('language_code', languageCode)
              .limit(1)
              .count();

      final count = response.count;
      return count > 0;
    } catch (e) {
      debugPrint('Error checking translations: $e');
      return false;
    }
  }

  /// Get heritage sites with optional filters
  Future<List<Map<String, dynamic>>> getHeritageSites({
    required String languageCode,
    Map<String, dynamic>? queryParams,
  }) async {
    try {
      var query = client
          .from('heritage_sites')
          .select('id, name, type, data, language_code, version')
          .eq('language_code', languageCode);

      // Apply additional query parameters if provided
      if (queryParams != null) {
        queryParams.forEach((key, value) {
          if (value != null) {
            query = query.eq(key, value);
          }
        });
      }

      final response = await query;
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error fetching heritage sites: $e');
      rethrow;
    }
  }

  /// Get a specific heritage site by ID and language
  Future<Map<String, dynamic>?> getHeritageSite({
    required String id,
    required String languageCode,
  }) async {
    try {
      final response =
          await client
              .from('heritage_sites')
              .select('id, name, type, data, language_code, version')
              .eq('id', id)
              .eq('language_code', languageCode)
              .maybeSingle();

      return response;
    } catch (e) {
      debugPrint('Error fetching heritage site: $e');
      // Try default language
      if (languageCode != 'eng_Latn') {
        return getHeritageSite(id: id, languageCode: 'eng_Latn');
      }
      return null;
    }
  }

  /// Get just the type of a heritage site
  Future<Map<String, dynamic>?> getHeritageSiteType(String id) async {
    try {
      final response =
          await client
              .from('heritage_sites')
              .select('type')
              .eq('id', id)
              .limit(1)
              .maybeSingle();

      return response;
    } catch (e) {
      debugPrint('Error fetching site type: $e');
      return null;
    }
  }

  /// Get nearby heritage sites using geospatial query
  Future<List<Map<String, dynamic>>> getNearbyHeritageSites(
    double lat,
    double lon,
    double radiusInKm, {
    String? languageCode,
  }) async {
    try {
      final lang = languageCode ?? 'eng_Latn';
      debugPrint(
        'Implementing client-side nearby sites for: lat=$lat, lon=$lon, radius=$radiusInKm, lang_code=$lang',
      );

      // Fetch all sites for the given language
      final allSites = await getHeritageSites(languageCode: lang);

      // Now filter by distance client-side
      final filteredSites = <Map<String, dynamic>>[];

      for (final site in allSites) {
        try {
          // Extract coordinates from the site data
          final siteData = site['data'] as Map<String, dynamic>;
          final location = siteData['location'] as Map<String, dynamic>?;

          if (location != null &&
              location.containsKey('latitude') &&
              location.containsKey('longitude')) {
            final siteLat = location['latitude'] as double;
            final siteLon = location['longitude'] as double;

            // Calculate distance
            // Note: This is a simple haversine formula implementation
            final distance = _calculateDistance(lat, lon, siteLat, siteLon);

            // Add to filtered list if within radius
            if (distance <= radiusInKm) {
              // Add distance to the site data for sorting
              site['distance'] = distance;
              filteredSites.add(site);
            }
          }
        } catch (e) {
          debugPrint('Error processing site for distance: $e');
          // Skip this site and continue
        }
      }

      // Sort by distance
      filteredSites.sort(
        (a, b) => (a['distance'] as double).compareTo(b['distance'] as double),
      );

      // Limit to 20 sites to avoid overwhelming the UI
      final limitedSites =
          filteredSites.length > 20
              ? filteredSites.sublist(0, 20)
              : filteredSites;

      debugPrint('Found ${limitedSites.length} nearby sites client-side');
      return limitedSites;
    } catch (e) {
      debugPrint('Error in client-side nearby sites: $e');
      return [];
    }
  }

  // Helper method to calculate distance between two coordinates (in km)
  double _calculateDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const R = 6371.0; // Earth radius in kilometers

    // Convert to radians
    final lat1Rad = lat1 * (pi / 180);
    final lon1Rad = lon1 * (pi / 180);
    final lat2Rad = lat2 * (pi / 180);
    final lon2Rad = lon2 * (pi / 180);

    // Haversine formula
    final dLat = lat2Rad - lat1Rad;
    final dLon = lon2Rad - lon1Rad;

    final a =
        sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1Rad) * cos(lat2Rad) * sin(dLon / 2) * sin(dLon / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));

    return R * c; // Distance in km
  }

  /// Search for heritage sites by query text
  Future<List<Map<String, dynamic>>> searchHeritageSites({
    required String query,
    required String languageCode,
    String? siteType,
  }) async {
    try {
      var searchQuery = client
          .from('heritage_sites')
          .select('id, name, type, data, language_code, version')
          .eq('language_code', languageCode)
          .or('name.ilike.%$query%,data->name.ilike.%$query%');

      // Add type filter if specified
      if (siteType != null && siteType != 'all') {
        searchQuery = searchQuery.eq('type', siteType);
      }

      final response = await searchQuery;
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error searching heritage sites: $e');
      return [];
    }
  }

  /// Get all regions
  Future<List<Map<String, dynamic>>> getRegions() async {
    try {
      final response = await client
          .from('regions')
          .select('id, name, data, version');

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error fetching regions: $e');
      rethrow;
    }
  }

  /// Get states for a specific region
  Future<List<Map<String, dynamic>>> getStates(String regionId) async {
    try {
      final response = await client
          .from('states')
          .select('id, name, region_id, data, version')
          .eq('region_id', regionId);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error fetching states: $e');
      rethrow;
    }
  }

  /// Get site counts by type for a region or state
  Future<Map<String, int>> getSiteTypeCounts({
    String? regionId,
    String? stateId,
    String? siteType,
  }) async {
    try {
      final params = <String, dynamic>{};

      if (regionId != null) params['region_id'] = regionId;
      if (stateId != null) params['state_id'] = stateId;
      if (siteType != null && siteType != 'all') params['site_type'] = siteType;

      final response = await client.rpc('get_site_type_counts', params: params);

      final result = <String, int>{};
      for (var item in response) {
        result[item['type'] as String] = item['count'] as int;
      }

      // Add total count
      int total = result.values.fold(0, (sum, count) => sum + count);
      result['all'] = total;

      return result;
    } catch (e) {
      debugPrint('Error getting site type counts: $e');
      return {'all': 0, 'temple': 0, 'mosque': 0, 'church': 0, 'monument': 0};
    }
  }

  /// Get image URL for a heritage site
  String getImageUrl(String siteId, String imageName) {
    return client.storage
        .from('site-images')
        .getPublicUrl('$siteId/$imageName');
  }
}
