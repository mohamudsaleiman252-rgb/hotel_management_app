import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

class DatabaseService {
  DatabaseService._();
  static final DatabaseService instance = DatabaseService._();
  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _open();
    return _db!;
  }

  Future<Database> _open() async {
    if (kIsWeb) {
      databaseFactory = databaseFactoryFfiWeb;
      return databaseFactory.openDatabase(
        'hotel_management.db',
        options: OpenDatabaseOptions(version: 1, onCreate: _onCreate),
      );
    }
    if (defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux ||
        defaultTargetPlatform == TargetPlatform.macOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
    if (defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux ||
        defaultTargetPlatform == TargetPlatform.macOS) {
      final dir = await getApplicationSupportDirectory();
      return databaseFactory.openDatabase(
        join(dir.path, 'hotel_management.db'),
        options: OpenDatabaseOptions(version: 1, onCreate: _onCreate),
      );
    }
    final dir = await getDatabasesPath();
    return openDatabase(
      join(dir, 'hotel_management.db'),
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute(
      '''CREATE TABLE users (
      id INTEGER PRIMARY KEY AUTOINCREMENT, full_name TEXT NOT NULL, email TEXT NOT NULL UNIQUE,
      phone TEXT, password_hash TEXT NOT NULL, role TEXT NOT NULL DEFAULT 'admin', created_at TEXT NOT NULL)''',
    );
    await db.execute(
      '''CREATE TABLE rooms (
      id INTEGER PRIMARY KEY AUTOINCREMENT, room_number TEXT NOT NULL UNIQUE, room_type TEXT NOT NULL,
      price REAL NOT NULL, description TEXT, status TEXT NOT NULL DEFAULT 'Available')''',
    );
    await db.execute(
      '''CREATE TABLE customers (
      id INTEGER PRIMARY KEY AUTOINCREMENT, full_name TEXT NOT NULL, phone TEXT NOT NULL,
      email TEXT UNIQUE, gender TEXT, nationality TEXT, identification TEXT UNIQUE, address TEXT)''',
    );
    await db.execute(
      '''CREATE TABLE bookings (
      id INTEGER PRIMARY KEY AUTOINCREMENT, customer_id INTEGER NOT NULL, room_id INTEGER NOT NULL,
      check_in TEXT NOT NULL, check_out TEXT, planned_check_out TEXT NOT NULL, nights INTEGER NOT NULL,
      room_price REAL NOT NULL, total REAL NOT NULL, advance REAL NOT NULL DEFAULT 0,
      balance REAL NOT NULL DEFAULT 0, status TEXT NOT NULL DEFAULT 'Active',
      FOREIGN KEY(customer_id) REFERENCES customers(id), FOREIGN KEY(room_id) REFERENCES rooms(id))''',
    );
    await db.execute(
      '''CREATE TABLE payments (
      id INTEGER PRIMARY KEY AUTOINCREMENT, booking_id INTEGER, customer_id INTEGER,
      amount REAL NOT NULL, method TEXT NOT NULL, payment_date TEXT NOT NULL, note TEXT,
      FOREIGN KEY(booking_id) REFERENCES bookings(id), FOREIGN KEY(customer_id) REFERENCES customers(id))''',
    );
  }

  Future<int> insert(String table, Map<String, Object?> values) async =>
      (await database).insert(table, values);
  Future<int> update(
    String table,
    Map<String, Object?> values,
    String where,
    List<Object?> args,
  ) async =>
      (await database).update(table, values, where: where, whereArgs: args);
  Future<int> delete(String table, String where, List<Object?> args) async =>
      (await database).delete(table, where: where, whereArgs: args);
  Future<List<Map<String, Object?>>> query(
    String table, {
    String? where,
    List<Object?>? whereArgs,
    String? orderBy,
  }) async => (await database).query(
    table,
    where: where,
    whereArgs: whereArgs,
    orderBy: orderBy,
  );
  Future<List<Map<String, Object?>>> rawQuery(
    String sql, [
    List<Object?>? args,
  ]) async => (await database).rawQuery(sql, args);
  Future<void> transaction(Future<void> Function(Transaction) action) async =>
      (await database).transaction(action);
}
