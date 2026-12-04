import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/entry.dart';

class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();
  static Database? _db;

  Future<Database> get database async {
    _db ??= await _init();
    return _db!;
  }

  Future<Database> _init() async {
    final path = join(await getDatabasesPath(), 'tracker.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE entries(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            amount REAL NOT NULL,
            category TEXT NOT NULL,
            date TEXT NOT NULL
          )
        ''');
      },
    );
  }

  // CREATE
  Future<int> insert(Entry e) async {
    final db = await database;
    final map = e.toMap()..remove('id');
    return db.insert('entries', map);
  }

  // READ
  Future<List<Entry>> getAll() async {
    final db = await database;
    final rows = await db.query('entries', orderBy: 'date DESC, id DESC');
    return rows.map(Entry.fromMap).toList();
  }

  // UPDATE
  Future<int> update(Entry e) async {
    final db = await database;
    return db.update('entries', e.toMap(), where: 'id = ?', whereArgs: [e.id]);
  }

  // DELETE
  Future<int> delete(int id) async {
    final db = await database;
    return db.delete('entries', where: 'id = ?', whereArgs: [id]);
  }
}
