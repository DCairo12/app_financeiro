import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import '../models/transaction_model.dart';
import '../models/user_model.dart';
import '../../core/constants.dart';

class LocalDatabase {
  static LocalDatabase? _instance;
  static Database? _database;

  LocalDatabase._internal();
  factory LocalDatabase() {
    _instance ??= LocalDatabase._internal();
    return _instance!;
  }

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    if (kIsWeb) databaseFactory = databaseFactoryFfiWeb;
    final path = kIsWeb ? AppConstants.dbName : join(await getDatabasesPath(), AppConstants.dbName);
    return await openDatabase(path, version: AppConstants.dbVersion, onCreate: _createTables);
  }

  Future<void> _createTables(Database db, int version) async {
    await db.execute("""
      CREATE TABLE ${AppConstants.usersTable} (
        id TEXT PRIMARY KEY, name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE, avatarUrl TEXT, createdAt TEXT NOT NULL
      )
    """);
    await db.execute("""
      CREATE TABLE ${AppConstants.transactionsTable} (
        id TEXT PRIMARY KEY, userId TEXT NOT NULL, title TEXT NOT NULL,
        amount REAL NOT NULL, date TEXT NOT NULL, type TEXT NOT NULL,
        category TEXT NOT NULL, note TEXT, isSynced INTEGER DEFAULT 0,
        FOREIGN KEY (userId) REFERENCES ${AppConstants.usersTable}(id)
      )
    """);
  }

  Future<void> upsertUser(UserModel user) async {
    final db = await database;
    await db.insert(AppConstants.usersTable, user.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> upsertTransaction(TransactionModel t) async {
    final db = await database;
    await db.insert(AppConstants.transactionsTable, t.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> upsertTransactions(List<TransactionModel> transactions) async {
    final db = await database;
    final batch = db.batch();
    for (final t in transactions) {
      batch.insert(AppConstants.transactionsTable, t.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  Future<List<TransactionModel>> getTransactionsByUser(String userId) async {
    final db = await database;
    final maps = await db.query(AppConstants.transactionsTable, where: 'userId = ?', whereArgs: [userId], orderBy: 'date DESC');
    return maps.map(TransactionModel.fromMap).toList();
  }

  Future<void> deleteTransaction(String id) async {
    final db = await database;
    await db.delete(AppConstants.transactionsTable, where: 'id = ?', whereArgs: [id]);
  }
}
