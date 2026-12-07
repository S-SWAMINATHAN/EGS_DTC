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
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE entries(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            amount REAL NOT NULL,
            category TEXT NOT NULL,
            type TEXT NOT NULL DEFAULT 'Home',
            owner TEXT NOT NULL DEFAULT '',
            date TEXT NOT NULL
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            "ALTER TABLE entries ADD COLUMN type TEXT NOT NULL DEFAULT 'Home'",
          );
          await db.execute(
            "ALTER TABLE entries ADD COLUMN owner TEXT NOT NULL DEFAULT ''",
          );
        }
      },
    );
  }

  // CREATE
  Future<int> insert(Entry e) async {
    final db = await database;
    final map = e.toMap()..remove('id');
    return db.insert('entries', map);
  }

  // READ (only this user's entries)
  Future<List<Entry>> getAll(String owner) async {
    final db = await database;
    final rows = await db.query(
      'entries',
      where: 'owner = ?',
      whereArgs: [owner],
      orderBy: 'date DESC, id DESC',
    );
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
