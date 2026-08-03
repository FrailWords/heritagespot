import 'dart:io';

import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseService {
  static const _assetPath = 'assets/heritage_spot.db.gz';
  static const _dbFileName = 'heritage_spot.db';

  static Database? _db;

  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  Future<Database> get database async {
    _db ??= await _openDatabase();
    return _db!;
  }

  Future<Database> _openDatabase() async {
    final dbPath = await _resolveDbPath();
    return openDatabase(dbPath, readOnly: true);
  }

  Future<String> _resolveDbPath() async {
    final dir = await getApplicationDocumentsDirectory();
    final dbFile = File(join(dir.path, _dbFileName));
    final versionFile = File(join(dir.path, '$_dbFileName.version'));

    // Tied to the app's own build number (already bumped every release) so
    // a new heritage_spot.db.gz can never ship without triggering re-extraction.
    final buildNumber = (await PackageInfo.fromPlatform()).buildNumber;
    final installedVersion =
        versionFile.existsSync() ? await versionFile.readAsString() : '';

    if (!dbFile.existsSync() || installedVersion != buildNumber) {
      await _extractDb(dbFile, versionFile, buildNumber);
    }

    return dbFile.path;
  }

  Future<void> _extractDb(File dbFile, File versionFile, String buildNumber) async {
    final compressed = await rootBundle.load(_assetPath);
    final bytes = compressed.buffer.asUint8List();
    final decompressed = GZipCodec().decode(bytes);
    await dbFile.writeAsBytes(decompressed, flush: true);
    await versionFile.writeAsString(buildNumber);
  }

  // Call this at app startup so the first query isn't slow
  Future<void> initialize() async {
    await database;
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
