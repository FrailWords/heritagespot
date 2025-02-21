import 'dart:convert';
import 'dart:developer';

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/temple.dart';
import 'location_service.dart';

class DatabaseService {
  static Database? _database;
  final _locationService = LocationService();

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
        version: 1,
        onCreate: _createDb,
      );
    } catch (e) {
      print('Database initialization error: $e');
      // If database is readonly, delete it and try again
      if (e.toString().contains('SQLITE_READONLY_DBMOVED')) {
        print('Attempting to recover from readonly database...');
        String path = join(await getDatabasesPath(), 'temple_guide.db');
        await deleteDatabase(path);
        return await openDatabase(
          path,
          version: 1,
          onCreate: _createDb,
        );
      }
      rethrow;
    }
  }

  Future<void> _createDb(Database db, int version) async {
    await db.execute('''
      CREATE TABLE temples(
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        location_data TEXT NOT NULL,
        history_data TEXT NOT NULL,
        architecture_data TEXT NOT NULL,
        deities_data TEXT NOT NULL,
        visiting_info_data TEXT NOT NULL,
        significance_data TEXT NOT NULL,
        festivals_data TEXT NOT NULL,
        common_queries_data TEXT NOT NULL,
        thumbnail TEXT,
        last_updated INTEGER
      )
    ''');

    await db.execute('''
      CREATE TABLE cached_images(
        url TEXT PRIMARY KEY,
        local_path TEXT NOT NULL,
        last_accessed INTEGER NOT NULL
      )
    ''');
  }

  Future<void> saveTemple(Temple temple) async {
    final db = await database;
    await db.insert('temples', {
      'id': temple.id,
      'name': temple.name,
      'location_data': json.encode({
        'latitude': temple.location.latitude,
        'longitude': temple.location.longitude,
        'elevation': temple.location.elevation,
        'address': temple.location.address,
        'directional_significance': temple.location.directionalSignificance,
        'nearby_landmarks': temple.location.nearbyLandmarks,
      }),
      'history_data': json.encode({
        'origin': temple.history.origin,
        'key_events':
            temple.history.keyEvents
                .map(
                  (e) => {
                    'date': e.date,
                    'event': e.event,
                    'significance': e.significance,
                  },
                )
                .toList(),
        'mythology': temple.history.mythology,
      }),
      'architecture_data': json.encode({
        'style': temple.architecture.style,
        'main_structures':
            temple.architecture.mainStructures
                .map(
                  (s) => {
                    'name': s.name,
                    'description': s.description,
                    'significance': s.significance,
                    'features': s.features,
                  },
                )
                .toList(),
        'conservation_status': temple.architecture.conservationStatus,
      }),
      'deities_data': json.encode(
        temple.deities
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
      ),
      'visiting_info_data': json.encode({
        'timings': temple.visitingInfo.timings.map(
          (key, value) => MapEntry(key, {
            'open': value.open,
            'close': value.close,
            'special_rituals': value.specialRituals,
          }),
        ),
        'dress_code': temple.visitingInfo.dressCode,
        'guidelines': temple.visitingInfo.guidelines,
        'accessibility': temple.visitingInfo.accessibility,
      }),
      'significance_data': json.encode({
        'religious': temple.significance.religious,
        'architectural': temple.significance.architectural,
        'cultural': temple.significance.cultural,
        'special_features': temple.significance.specialFeatures,
      }),
      'festivals_data': json.encode(
        temple.festivals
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
      ),
      'common_queries_data': json.encode(
        temple.commonQueries
            .map(
              (q) => {
                'question': q.question,
                'answer': q.answer,
                'category': q.category,
              },
            )
            .toList(),
      ),
      'thumbnail': temple.thumbnail,
      'last_updated': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Temple>> getNearbyTemples(
    double lat,
    double lon,
    double radiusInKm,
  ) async {
    final db = await database;
    final temples = await db.query('temples');

    print("🔍 Total temples in database: ${temples.length}");
    print("🔍 First temple data sample: ${temples.firstOrNull}");
    print("🔍 Searching for temples within $radiusInKm km of ($lat, $lon)");

    final nearbyTemples = temples
        .map((data) {
          final locationData = json.decode(data['location_data'] as String);
          final historyData = json.decode(data['history_data'] as String);
          final architectureData = json.decode(
            data['architecture_data'] as String,
          );
          final deitiesData =
              json.decode(data['deities_data'] as String) as List;
          final visitingInfoData = json.decode(
            data['visiting_info_data'] as String,
          );
          final significanceData = json.decode(
            data['significance_data'] as String,
          );
          final festivalsData =
              json.decode(data['festivals_data'] as String) as List;
          final commonQueriesData =
              json.decode(data['common_queries_data'] as String) as List;

          return Temple.fromJson({
            'id': data['id'],
            'name': data['name'],
            'thumbnail': data['thumbnail'],
            'location': locationData,
            'history': historyData,
            'architecture': architectureData,
            'deities': deitiesData,
            'visiting_info': visitingInfoData,
            'significance': significanceData,
            'festivals': festivalsData,
            'common_queries': commonQueriesData,
          });
        })
        .where((temple) {
          final distanceInKm = _locationService.calculateDistance(
            lat,
            lon,
            temple.location.latitude,
            temple.location.longitude,
          );
          log("Temple: ${temple.name}");
          log(
            "Location: (${temple.location.latitude}, ${temple.location.longitude})",
          );
          log("Distance: $distanceInKm km");
          log("Within radius? ${distanceInKm <= radiusInKm}");
          log("Distance to ${temple.name}: $distanceInKm km");
          return distanceInKm <= radiusInKm;
        })
        .toList();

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
      print("🔄 Comparing distances: ${a.name}($distanceA km) vs ${b.name}($distanceB km)");
      return distanceA.compareTo(distanceB);  // Ascending order
    });

    print("✅ Found ${nearbyTemples.length} temples within radius");
    return nearbyTemples;
  }

  Future<Temple?> getTemple(String id) async {
    final db = await database;
    final temples = await db.query('temples', where: 'id = ?', whereArgs: [id]);

    if (temples.isEmpty) return null;

    final data = temples.first;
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
      'thumbnail': data['thumbnail'],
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

  Future<List<Temple>> getAllTemples() async {
    final db = await database;
    final temples = await db.query('temples');
    print("📚 Raw database records: ${temples.length}");

    return temples.map((data) {
      final locationData = json.decode(data['location_data'] as String);
      final historyData = json.decode(data['history_data'] as String);
      final architectureData = json.decode(data['architecture_data'] as String);
      final deitiesData = json.decode(data['deities_data'] as String) as List;
      final visitingInfoData = json.decode(data['visiting_info_data'] as String);
      final significanceData = json.decode(data['significance_data'] as String);
      final festivalsData = json.decode(data['festivals_data'] as String) as List;
      final commonQueriesData = json.decode(data['common_queries_data'] as String) as List;

      return Temple.fromJson({
        'id': data['id'],
        'name': data['name'],
        'thumbnail': data['thumbnail'],
        'location': locationData,
        'history': historyData,
        'architecture': architectureData,
        'deities': deitiesData,
        'visiting_info': visitingInfoData,
        'significance': significanceData,
        'festivals': festivalsData,
        'common_queries': commonQueriesData,
      });
    }).toList();
  }

  Future<List<Temple>> searchTemples(String query) async {
    final db = await database;
    final temples = await db.query('temples');
    final normalizedQuery = query.toLowerCase().trim();

    return temples
        .map((data) {
          // Convert all the data fields
          final locationData = json.decode(data['location_data'] as String);
          final historyData = json.decode(data['history_data'] as String);
          final architectureData = json.decode(
            data['architecture_data'] as String,
          );
          final deitiesData =
              json.decode(data['deities_data'] as String) as List;
          final visitingInfoData = json.decode(
            data['visiting_info_data'] as String,
          );
          final significanceData = json.decode(
            data['significance_data'] as String,
          );
          final festivalsData =
              json.decode(data['festivals_data'] as String) as List;
          final commonQueriesData =
              json.decode(data['common_queries_data'] as String) as List;

          return Temple.fromJson({
            'id': data['id'],
            'name': data['name'],
            'thumbnail': data['thumbnail'],
            'location': locationData,
            'history': historyData,
            'architecture': architectureData,
            'deities': deitiesData,
            'visiting_info': visitingInfoData,
            'significance': significanceData,
            'festivals': festivalsData,
            'common_queries': commonQueriesData,
          });
        })
        .where((temple) {
          // Create a searchable text combining all relevant fields
          final searchableText =
              [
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
              ].join(' ').toLowerCase();

          return searchableText.contains(normalizedQuery);
        })
        .toList();
  }
}
