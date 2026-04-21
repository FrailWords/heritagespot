import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseService {
  static const _assetPath = 'assets/heritage_spot.db.gz';
  static const _dbFileName = 'heritage_spot.db';
  // Bump this when you ship a new heritage_spot.db.gz
  static const _dbVersion = 1;
  static const _versionKey = 'db_asset_version';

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

    final installedVersion = versionFile.existsSync()
        ? int.tryParse(await versionFile.readAsString()) ?? 0
        : 0;

    if (!dbFile.existsSync() || installedVersion < _dbVersion) {
      await _extractDb(dbFile, versionFile);
    }

    return dbFile.path;
  }

  Future<void> _extractDb(File dbFile, File versionFile) async {
    final compressed = await rootBundle.load(_assetPath);
    final bytes = compressed.buffer.asUint8List();
    final decompressed = GZipCodec().decode(bytes);
    await dbFile.writeAsBytes(decompressed, flush: true);
    await versionFile.writeAsString('$_dbVersion');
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
