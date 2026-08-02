import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/heritage_site.dart';
import '../models/language.dart';
import '../models/region.dart' as app_region;
import 'database_service.dart';
import 'location_service.dart';

class HeritageSiteService {
  static const String DEFAULT_LANGUAGE = 'eng_Latn';

  static final HeritageSiteService _instance = HeritageSiteService._internal();
  factory HeritageSiteService() => _instance;
  HeritageSiteService._internal();

  final _db = DatabaseService();
  final _locationService = LocationService();

  List<HeritageSite> _cachedSearchResults = [];

  // ── Language prefs ──────────────────────────────────────────────────────────

  Future<String> getCurrentLanguageCode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('current_language') ?? DEFAULT_LANGUAGE;
  }

  Future<void> setCurrentLanguageCode(String languageCode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('current_language', languageCode);
  }

  Future<List<Language>> getLanguages() async {
    return Language.allCodes
        .map((code) => Language(
              code: code,
              name: Language.getName(code),
              nativeName: Language.getNativeName(code),
            ))
        .toList();
  }

  Future<bool> hasTranslations(String languageCode) async {
    final db = await _db.database;
    final result = await db.rawQuery(
      'SELECT 1 FROM heritage_sites WHERE language_code = ? LIMIT 1',
      [languageCode],
    );
    return result.isNotEmpty;
  }

  // ── Single site ─────────────────────────────────────────────────────────────

  Future<HeritageSite?> getSite(String id, {String? languageCode}) async {
    final lang = languageCode ?? await getCurrentLanguageCode();
    final site = await _querySite(id, lang);
    if (site != null) return site;
    if (lang != DEFAULT_LANGUAGE) return _querySite(id, DEFAULT_LANGUAGE);
    return null;
  }

  Future<HeritageSite?> _querySite(String id, String lang) async {
    final db = await _db.database;
    final rows = await db.query(
      'heritage_sites',
      columns: ['data'],
      where: 'id = ? AND language_code = ?',
      whereArgs: [id, lang],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _siteFromRow(rows.first);
  }

  // ── All sites ───────────────────────────────────────────────────────────────

  Future<List<HeritageSite>> getAllSites({
    String? languageCode,
    String? siteType, // a type_group id (see heritage_theme chip bar), or 'all'
    int? limit,
  }) async {
    final lang = languageCode ?? await getCurrentLanguageCode();
    final sites = await _queryAllSites(lang, siteType, limit: limit);
    if (sites.isNotEmpty) return sites;
    if (lang != DEFAULT_LANGUAGE) {
      return _queryAllSites(DEFAULT_LANGUAGE, siteType, limit: limit);
    }
    return [];
  }

  Future<List<HeritageSite>> _queryAllSites(
    String lang,
    String? siteType, {
    int? limit,
  }) async {
    final db = await _db.database;
    final where = siteType != null && siteType != 'all'
        ? 'language_code = ? AND type_group = ?'
        : 'language_code = ?';
    final args = siteType != null && siteType != 'all'
        ? [lang, siteType]
        : [lang];
    final rows = await db.query(
      'heritage_sites',
      columns: ['data'],
      where: where,
      whereArgs: args,
      limit: limit,
    );
    return rows.map(_siteFromRow).toList();
  }

  // ── Nearby sites ────────────────────────────────────────────────────────────

  Future<List<HeritageSite>> getNearbyHeritageSites(
    double lat,
    double lon,
    double radiusInKm, {
    String? languageCode,
  }) async {
    final lang = languageCode ?? await getCurrentLanguageCode();

    // Bounding box pre-filter to avoid scanning the whole table
    final latDelta = radiusInKm / 111.0;
    final lonDelta = radiusInKm / (111.0 * cos(lat * pi / 180));

    final db = await _db.database;
    final rows = await db.query(
      'heritage_sites',
      columns: ['data', 'latitude', 'longitude'],
      where: '''
        language_code = ?
        AND latitude  BETWEEN ? AND ?
        AND longitude BETWEEN ? AND ?
      ''',
      whereArgs: [
        lang,
        lat - latDelta, lat + latDelta,
        lon - lonDelta, lon + lonDelta,
      ],
    );

    final sites = <HeritageSite>[];
    for (final row in rows) {
      final siteLat = row['latitude'] as double?;
      final siteLon = row['longitude'] as double?;
      if (siteLat == null || siteLon == null) continue;
      final dist = _locationService.calculateDistance(lat, lon, siteLat, siteLon);
      if (dist <= radiusInKm) sites.add(_siteFromRow(row));
    }

    sites.sort((a, b) {
      final da = _locationService.calculateDistance(lat, lon, a.location.latitude, a.location.longitude);
      final db2 = _locationService.calculateDistance(lat, lon, b.location.latitude, b.location.longitude);
      return da.compareTo(db2);
    });

    if (sites.isNotEmpty || lang == DEFAULT_LANGUAGE) return sites;
    return getNearbyHeritageSites(lat, lon, radiusInKm, languageCode: DEFAULT_LANGUAGE);
  }

  // ── Regional browse ─────────────────────────────────────────────────────────

  Future<List<HeritageSite>> getSitesByState(
    String stateId, {
    String? languageCode,
    String? siteType,
  }) async {
    final lang = languageCode ?? await getCurrentLanguageCode();
    final db = await _db.database;

    final where = siteType != null && siteType != 'all'
        ? 'hs.language_code = ? AND ss.state_id = ? AND hs.type_group = ?'
        : 'hs.language_code = ? AND ss.state_id = ?';
    final args = siteType != null && siteType != 'all'
        ? [lang, stateId, siteType]
        : [lang, stateId];

    final rows = await db.rawQuery('''
      SELECT hs.data
      FROM heritage_sites hs
      JOIN site_states ss ON ss.site_id = hs.id
      WHERE $where
    ''', args);

    return rows.map(_siteFromRow).toList();
  }

  Future<List<HeritageSite>> getSitesByRegion(
    String regionId, {
    String? languageCode,
    String? siteType,
  }) async {
    final lang = languageCode ?? await getCurrentLanguageCode();
    final db = await _db.database;

    final where = siteType != null && siteType != 'all'
        ? 'hs.language_code = ? AND st.region_id = ? AND hs.type_group = ?'
        : 'hs.language_code = ? AND st.region_id = ?';
    final args = siteType != null && siteType != 'all'
        ? [lang, regionId, siteType]
        : [lang, regionId];

    final rows = await db.rawQuery('''
      SELECT hs.data
      FROM heritage_sites hs
      JOIN site_states ss ON ss.site_id = hs.id
      JOIN states st      ON st.id = ss.state_id
      WHERE $where
    ''', args);

    return rows.map(_siteFromRow).toList();
  }

  Future<List<app_region.Region>> loadRegionalHeritageSiteData({
    String? languageCode,
    String? siteType,
  }) async {
    final lang = languageCode ?? await getCurrentLanguageCode();
    final db = await _db.database;

    final regions = app_region.Region.getAllRegions();

    final rows = await db.rawQuery('''
      SELECT ss.state_id, hs.id AS site_id, hs.type_group
      FROM heritage_sites hs
      JOIN site_states ss ON ss.site_id = hs.id
      WHERE hs.language_code = ?
      ${siteType != null && siteType != 'all' ? 'AND hs.type_group = ?' : ''}
    ''', siteType != null && siteType != 'all' ? [lang, siteType] : [lang]);

    for (final row in rows) {
      final stateId   = row['state_id']   as String;
      final siteId    = row['site_id']    as String;
      final typeGroup = row['type_group'] as String;

      for (final region in regions) {
        final state = region.states.where((s) => s.id == stateId).firstOrNull;
        state?.addSiteWithType(siteId, typeGroup);
      }
    }

    return regions;
  }

  // ── Search ──────────────────────────────────────────────────────────────────

  Future<List<HeritageSite>> searchHeritageSites(
    String query, {
    String? languageCode,
    String? siteType,
  }) async {
    final lang = languageCode ?? await getCurrentLanguageCode();
    final db = await _db.database;

    final like = '%${query.toLowerCase()}%';
    final where = siteType != null && siteType != 'all'
        ? 'language_code = ? AND type_group = ? AND LOWER(name) LIKE ?'
        : 'language_code = ? AND LOWER(name) LIKE ?';
    final args = siteType != null && siteType != 'all'
        ? [lang, siteType, like]
        : [lang, like];

    final rows = await db.query(
      'heritage_sites',
      columns: ['data'],
      where: where,
      whereArgs: args,
    );

    final results = rows.map(_siteFromRow).toList();
    cacheSearchResults(results);

    if (results.isNotEmpty || lang == DEFAULT_LANGUAGE) return results;
    return searchHeritageSites(query, languageCode: DEFAULT_LANGUAGE, siteType: siteType);
  }

  // ── Site type counts ────────────────────────────────────────────────────────

  Future<Map<String, int>> getSiteTypeCounts({
    String? regionId,
    String? stateId,
    String? siteType,
  }) async {
    final db = await _db.database;
    final counts = <String, int>{
      'all': 0,
      'temples_sacred_sites': 0,
      'gurdwaras': 0,
      'mosques': 0,
      'churches': 0,
      'monasteries': 0,
      'forts_palaces': 0,
      'monuments_heritage': 0,
    };

    String query;
    List<Object?> args;

    if (stateId != null) {
      query = '''
        SELECT hs.type_group, COUNT(*) AS n
        FROM heritage_sites hs
        JOIN site_states ss ON ss.site_id = hs.id
        WHERE hs.language_code = ? AND ss.state_id = ?
        GROUP BY hs.type_group
      ''';
      args = [DEFAULT_LANGUAGE, stateId];
    } else if (regionId != null) {
      query = '''
        SELECT hs.type_group, COUNT(*) AS n
        FROM heritage_sites hs
        JOIN site_states ss ON ss.site_id  = hs.id
        JOIN states st      ON st.id       = ss.state_id
        WHERE hs.language_code = ? AND st.region_id = ?
        GROUP BY hs.type_group
      ''';
      args = [DEFAULT_LANGUAGE, regionId];
    } else {
      query = '''
        SELECT type_group, COUNT(*) AS n
        FROM heritage_sites
        WHERE language_code = ?
        GROUP BY type_group
      ''';
      args = [DEFAULT_LANGUAGE];
    }

    final rows = await db.rawQuery(query, args);
    for (final row in rows) {
      final typeGroup = row['type_group'] as String;
      final n         = row['n']          as int;
      counts['all'] = (counts['all'] ?? 0) + n;
      counts[typeGroup] = n;
    }

    return counts;
  }

  Future<int?> countTotalSites({String? languageCode}) async {
    final db = await _db.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS n FROM heritage_sites WHERE language_code = ?',
      [DEFAULT_LANGUAGE],
    );
    return result.first['n'] as int?;
  }

  // ── Startup / compat ────────────────────────────────────────────────────────

  Future<bool> isDataAlreadyLoaded() async {
    // With bundled SQLite the data is always present after first launch
    try {
      await _db.database;
      return true;
    } catch (_) {
      return false;
    }
  }

  // ── Search cache ────────────────────────────────────────────────────────────

  void cacheSearchResults(List<HeritageSite> results) {
    _cachedSearchResults = List.from(results);
  }

  List<HeritageSite> getCachedSearchResults() => _cachedSearchResults;
  bool hasCachedResults() => _cachedSearchResults.isNotEmpty;
  void clearSearchCache() => _cachedSearchResults = [];

  // ── Helpers ─────────────────────────────────────────────────────────────────

  HeritageSite _siteFromRow(Map<String, Object?> row) {
    final json = jsonDecode(row['data'] as String) as Map<String, dynamic>;
    return HeritageSite.fromJson(json);
  }
}
