import 'package:sqflite/sqflite.dart';
import '../models/scan_result.dart';
import '../core/constants.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = '$dbPath/skinsense.db';
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE scans (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            modelType INTEGER NOT NULL,
            imagePath TEXT NOT NULL,
            predictedClass TEXT NOT NULL,
            confidence REAL NOT NULL,
            probabilities TEXT NOT NULL,
            bodyLocation TEXT NOT NULL,
            riskLevel INTEGER NOT NULL,
            timestamp TEXT NOT NULL
          )
        ''');
      },
    );
  }

  Future<int> insertScan(ScanResult scan) async {
    final db = await database;
    return db.insert('scans', scan.toMap());
  }

  Future<List<ScanResult>> getAllScans() async {
    final db = await database;
    final maps = await db.query('scans', orderBy: 'timestamp DESC');
    return maps.map((m) => ScanResult.fromMap(m)).toList();
  }

  Future<List<ScanResult>> getScansByModel(ModelType modelType) async {
    final db = await database;
    final maps = await db.query(
      'scans',
      where: 'modelType = ?',
      whereArgs: [modelType.index],
      orderBy: 'timestamp DESC',
    );
    return maps.map((m) => ScanResult.fromMap(m)).toList();
  }

  Future<List<ScanResult>> getScansForLocation(
    String bodyLocation,
    ModelType modelType,
  ) async {
    final db = await database;
    final maps = await db.query(
      'scans',
      where: 'bodyLocation = ? AND modelType = ?',
      whereArgs: [bodyLocation, modelType.index],
      orderBy: 'timestamp DESC',
    );
    return maps.map((m) => ScanResult.fromMap(m)).toList();
  }

  Future<void> deleteScan(int id) async {
    final db = await database;
    await db.delete('scans', where: 'id = ?', whereArgs: [id]);
  }
}
