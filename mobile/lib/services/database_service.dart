import 'dart:math';

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/temple.dart';

class DatabaseService {
  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'temple_guide.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDb,
    );
  }

  Future<void> _createDb(Database db, int version) async {
    await db.execute('''
      CREATE TABLE temples(
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL,
        address TEXT NOT NULL,
        thumbnail TEXT,
        brief TEXT,
        full_data TEXT,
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
    await db.insert(
      'temples',
      {
        'id': temple.id,
        'name': temple.name,
        'latitude': temple.location.latitude,
        'longitude': temple.location.longitude,
        'address': temple.location.address,
        'thumbnail': temple.thumbnail,
        'brief': temple.brief,
        'full_data': temple.fullData != null ? temple.fullData.toString() : null,
        'last_updated': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Temple>> getNearbyTemples(double lat, double lon, double radius) async {
    final db = await database;
    final temples = await db.query('temples');
    
    return temples.map((data) => Temple.fromJson({
      'id': data['id'],
      'name': data['name'],
      'location': {
        'latitude': data['latitude'],
        'longitude': data['longitude'],
        'address': data['address'],
      },
      'thumbnail': data['thumbnail'],
      'brief': data['brief'],
      'fullData': data['full_data'],
    })).where((temple) {
      // Basic distance calculation
      final dlat = temple.location.latitude - lat;
      final dlon = temple.location.longitude - lon;
      final distance = sqrt(dlat * dlat + dlon * dlon) * 111; // Rough km
      return distance <= radius;
    }).toList();
  }

  Future<Temple?> getTemple(String id) async {
    final db = await database;
    final temples = await db.query(
      'temples',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (temples.isEmpty) return null;
    return Temple.fromJson({
      'id': temples[0]['id'],
      'name': temples[0]['name'],
      'location': {
        'latitude': temples[0]['latitude'],
        'longitude': temples[0]['longitude'],
        'address': temples[0]['address'],
      },
      'thumbnail': temples[0]['thumbnail'],
      'brief': temples[0]['brief'],
      'fullData': temples[0]['full_data'],
    });
  }
}
