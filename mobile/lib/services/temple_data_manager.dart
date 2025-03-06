import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:flutter/services.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../models/temple.dart';

class TempleDataManager {
  static final TempleDataManager _instance = TempleDataManager._internal();
  factory TempleDataManager() => _instance;
  TempleDataManager._internal();

  static Database? _database;

  // Fixed the key to be exactly 32 bytes (256 bits) for AES-256
  final _encryptionKey = encrypt.Key.fromUtf8('12345678901234567890123456789012');
  final _iv = encrypt.IV.fromLength(16);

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
        onUpgrade: _upgradeDb,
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
        encrypted_data TEXT NOT NULL,
        data_hash TEXT NOT NULL,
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

  Future<void> _upgradeDb(Database db, int oldVersion, int newVersion) async {
    // Handle database migrations if needed in the future
    if (oldVersion < 2) {
      // Example migration for future use
    }
  }

  // Load temple data from bundled assets
  Future<void> loadTempleDataFromAssets() async {
    try {
      final db = await database;

      // Check if the database already has temples
      final count = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM temples')
      );

      if (count != null && count > 0) {
        print('Temple data already loaded in database');
        return;
      }

      // For debugging: Let's first check if we can access the asset
      try {
        final manifestContent = await rootBundle.loadString('AssetManifest.json');
        final Map<String, dynamic> manifestMap = json.decode(manifestContent);

        print('Available asset paths:');
        for (var key in manifestMap.keys) {
          if (key.contains('data/')) {
            print('  $key');
          }
        }
      } catch (e) {
        print('Error accessing asset manifest: $e');
      }

      try {
        // Load the master temple list
        final String templeListJson = await rootBundle.loadString('assets/data/temple_list.json');
        print('Successfully loaded temple list: ${templeListJson.substring(0, min(100, templeListJson.length))}...');

        final List<dynamic> templeList = json.decode(templeListJson);
        print('Parsed ${templeList.length} temples from list');

        // Begin a transaction for faster inserts
        await db.transaction((txn) async {
          for (var templeInfo in templeList) {
            try {
              final String templeId = templeInfo['id'];
              final String templeName = templeInfo['name'];

              print('Loading temple data for: $templeName ($templeId)');

              // Load detailed temple data from individual JSON files
              final String templeDataJson = await rootBundle.loadString('assets/data/temples/$templeId.json');
              print('Loaded JSON data length: ${templeDataJson.length}');

              // Encrypt the temple data
              final String encryptedData = _encryptData(templeDataJson);
              print('Encrypted data length: ${encryptedData.length}');

              // Create a hash of the original data for integrity verification
              final String dataHash = _createHash(templeDataJson);

              await txn.insert('temples', {
                'id': templeId,
                'name': templeName,
                'encrypted_data': encryptedData,
                'data_hash': dataHash,
                'last_updated': DateTime.now().millisecondsSinceEpoch,
              });

              print('Saved temple data for: $templeName');
            } catch (e) {
              print('Error processing temple: ${templeInfo['id']}: $e');
            }
          }
        });

        print('Successfully loaded all temple data');
      } catch (e) {
        print('Error loading temple data from JSON: $e');
        rethrow;
      }
    } catch (e) {
      print('Error loading temple data from assets: $e');
      rethrow;
    }
  }

  // Encrypt temple data
  String _encryptData(String data) {
    final encrypter = encrypt.Encrypter(encrypt.AES(_encryptionKey));
    final encrypted = encrypter.encrypt(data, iv: _iv);
    return encrypted.base64;
  }

  // Decrypt temple data
  String _decryptData(String encryptedData) {
    final encrypter = encrypt.Encrypter(encrypt.AES(_encryptionKey));
    final encrypted = encrypt.Encrypted.fromBase64(encryptedData);
    return encrypter.decrypt(encrypted, iv: _iv);
  }

  // Create a hash for data integrity verification
  String _createHash(String data) {
    final bytes = utf8.encode(data);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  // Verify data integrity
  bool _verifyDataIntegrity(String data, String storedHash) {
    final calculatedHash = _createHash(data);
    return calculatedHash == storedHash;
  }

  // Get a temple by ID with integrity verification
  Future<Temple?> getTemple(String id) async {
    final db = await database;
    final temples = await db.query('temples',
        where: 'id = ?',
        whereArgs: [id]
    );

    if (temples.isEmpty) return null;

    final data = temples.first;
    final encryptedData = data['encrypted_data'] as String;
    final storedHash = data['data_hash'] as String;

    // Decrypt the data
    final decryptedData = _decryptData(encryptedData);

    // Verify data integrity
    if (!_verifyDataIntegrity(decryptedData, storedHash)) {
      print('Data integrity check failed for temple: $id');
      throw Exception('Data integrity check failed. Temple data may have been tampered with.');
    }

    // Parse the JSON and create a Temple object
    final templeJson = json.decode(decryptedData);
    return Temple.fromJson(templeJson);
  }

  // Get all temples with basic info (no need to decrypt everything for listing)
  Future<List<Temple>> getAllTemples() async {
    final db = await database;
    final temples = await db.query('temples');

    return Future.wait(temples.map((data) async {
      final encryptedData = data['encrypted_data'] as String;
      final storedHash = data['data_hash'] as String;

      // Decrypt the data
      final decryptedData = _decryptData(encryptedData);

      // Verify data integrity
      if (!_verifyDataIntegrity(decryptedData, storedHash)) {
        print('Data integrity check failed for temple: ${data['id']}');
        throw Exception('Data integrity check failed. Temple data may have been tampered with.');
      }

      // Parse the JSON and create a Temple object
      final templeJson = json.decode(decryptedData);
      return Temple.fromJson(templeJson);
    }).toList());
  }

  // Search temples by query
  Future<List<Temple>> searchTemples(String query) async {
    final allTemples = await getAllTemples();
    final normalizedQuery = query.toLowerCase().trim();

    return allTemples.where((temple) {
      // Create a searchable text combining all relevant fields
      final searchableText = [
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
    }).toList();
  }

  // Helper function to get the minimum of two integers
  int min(int a, int b) {
    return a < b ? a : b;
  }
}