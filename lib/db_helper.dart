import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DBHelper {
  static Database? _database;
  static Map<String, dynamic>? currentUser;

  static int? get currentUserId =>
      currentUser == null ? null : currentUser!['id'] as int?;

  static Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await initDB();
    await _restoreSession();
    return _database!;
  }

  static Future<Database> initDB() async {
    final path = join(await getDatabasesPath(), 'tasks.db');
    return openDatabase(
      path,
      version: 5,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE users(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            email TEXT NOT NULL UNIQUE,
            password_salt TEXT NOT NULL,
            password_hash TEXT NOT NULL,
            created_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE app_session(
            id INTEGER PRIMARY KEY CHECK (id = 1),
            user_id INTEGER
          )
        ''');
        await db.insert('app_session', {'id': 1, 'user_id': null});
        await db.execute('''
          CREATE TABLE tasks(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL,
            title TEXT NOT NULL,
            amount REAL NOT NULL,
            category TEXT NOT NULL,
            date TEXT NOT NULL,
            type TEXT NOT NULL DEFAULT 'Expense',
            payment_method TEXT NOT NULL DEFAULT 'Cash'
          )
        ''');
        await _createExtraTables(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 4) {
          if (oldVersion < 2) {
            await db.execute(
              "ALTER TABLE tasks ADD COLUMN type TEXT NOT NULL DEFAULT 'Expense'",
            );
          }
          if (oldVersion < 3) {
            await db.execute(
              "ALTER TABLE tasks ADD COLUMN payment_method TEXT NOT NULL DEFAULT 'Cash'",
            );
          }
          await db.execute('''
            CREATE TABLE IF NOT EXISTS users(
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              name TEXT NOT NULL,
              email TEXT NOT NULL UNIQUE,
              password_salt TEXT NOT NULL,
              password_hash TEXT NOT NULL,
              created_at TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE IF NOT EXISTS app_session(
              id INTEGER PRIMARY KEY CHECK (id = 1),
              user_id INTEGER
            )
          ''');
          await db.execute(
            'INSERT OR IGNORE INTO app_session(id, user_id) VALUES(1, NULL)',
          );
          await db.execute('''
            CREATE TABLE IF NOT EXISTS budgets(
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              category TEXT NOT NULL,
              amount REAL NOT NULL,
              month TEXT NOT NULL,
              UNIQUE(category, month)
            )
          ''');
          await db.execute('''
            CREATE TABLE IF NOT EXISTS savings_goals(
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              title TEXT NOT NULL,
              target REAL NOT NULL,
              saved REAL NOT NULL DEFAULT 0,
              deadline TEXT
            )
          ''');
          await db.execute('ALTER TABLE tasks ADD COLUMN user_id INTEGER');
          await db.execute('ALTER TABLE budgets ADD COLUMN user_id INTEGER');
          await db.execute(
            'ALTER TABLE savings_goals ADD COLUMN user_id INTEGER',
          );

          final legacy = await db.query(
            'users',
            where: 'email = ?',
            whereArgs: ['legacy@expenseflow.local'],
            limit: 1,
          );
          int legacyUserId;
          if (legacy.isEmpty) {
            final salt = _newSalt();
            legacyUserId = await db.insert('users', {
              'name': 'My ExpenseFlow',
              'email': 'legacy@expenseflow.local',
              'password_salt': salt,
              'password_hash': _hash('expenseflow-legacy-migrated', salt),
              'created_at': DateTime.now().toIso8601String(),
            });
          } else {
            legacyUserId = legacy.first['id'] as int;
          }
          await db.execute(
            'UPDATE tasks SET user_id = ? WHERE user_id IS NULL',
            [legacyUserId],
          );
          await db.execute(
            'UPDATE budgets SET user_id = ? WHERE user_id IS NULL',
            [legacyUserId],
          );
          await db.execute(
            'UPDATE savings_goals SET user_id = ? WHERE user_id IS NULL',
            [legacyUserId],
          );

          await db.execute('''
            CREATE TABLE budgets_v4(
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              user_id INTEGER NOT NULL,
              category TEXT NOT NULL,
              amount REAL NOT NULL,
              month TEXT NOT NULL,
              UNIQUE(user_id, category, month)
            )
          ''');
          await db.execute('''
            INSERT INTO budgets_v4(id, user_id, category, amount, month)
            SELECT id, user_id, category, amount, month FROM budgets
          ''');
          await db.execute('DROP TABLE budgets');
          await db.execute('ALTER TABLE budgets_v4 RENAME TO budgets');
        }
        if (oldVersion < 5) {
          await _createProfileTable(db);
        }
      },
    );
  }

  static Future<void> _createExtraTables(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS budgets(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        category TEXT NOT NULL,
        amount REAL NOT NULL,
        month TEXT NOT NULL,
        UNIQUE(user_id, category, month)
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS savings_goals(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        target REAL NOT NULL,
        saved REAL NOT NULL DEFAULT 0,
        deadline TEXT
      )
    ''');
    await _createProfileTable(db);
  }

  static Future<void> _createProfileTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS user_preferences(
        user_id INTEGER PRIMARY KEY,
        phone TEXT,
        profile_image TEXT,
        currency TEXT NOT NULL DEFAULT 'INR',
        theme TEXT NOT NULL DEFAULT 'Light',
        notifications_enabled INTEGER NOT NULL DEFAULT 1
      )
    ''');
  }

  static String _newSalt() {
    final random = Random.secure();
    return base64Url.encode(List<int>.generate(16, (_) => random.nextInt(256)));
  }

  static String _hash(String password, String salt) =>
      sha256.convert(utf8.encode('$salt:$password')).toString();

  static Future<Map<String, dynamic>> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final db = await database;
    final normalizedEmail = email.trim().toLowerCase();
    if (name.trim().isEmpty || normalizedEmail.isEmpty || password.length < 6) {
      throw Exception('Enter a name and use a password with 6+ characters');
    }
    final existing = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [normalizedEmail],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      throw Exception('An account already exists with this email');
    }
    final salt = _newSalt();
    final id = await db.insert('users', {
      'name': name.trim(),
      'email': normalizedEmail,
      'password_salt': salt,
      'password_hash': _hash(password, salt),
      'created_at': DateTime.now().toIso8601String(),
    });
    final legacy = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: ['legacy@expenseflow.local'],
      limit: 1,
    );
    if (legacy.isNotEmpty) {
      final legacyId = legacy.first['id'] as int;
      await db.execute('UPDATE tasks SET user_id = ? WHERE user_id = ?', [
        id,
        legacyId,
      ]);
      await db.execute('UPDATE budgets SET user_id = ? WHERE user_id = ?', [
        id,
        legacyId,
      ]);
      await db.execute(
        'UPDATE savings_goals SET user_id = ? WHERE user_id = ?',
        [id, legacyId],
      );
    }
    final user = await getUser(id);
    await setSession(user);
    return user;
  }

  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final db = await database;
    final rows = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email.trim().toLowerCase()],
      limit: 1,
    );
    if (rows.isEmpty) throw Exception('Incorrect email or password');
    final user = rows.first;
    final expected = user['password_hash'] as String;
    final actual = _hash(password, user['password_salt'] as String);
    if (actual != expected) throw Exception('Incorrect email or password');
    await setSession(user);
    return user;
  }

  static Future<Map<String, dynamic>> getUser(int id) async {
    final rows = await (await database).query(
      'users',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) throw Exception('User not found');
    return rows.first;
  }

  static Future<Map<String, dynamic>> getProfile() async {
    final id = currentUserId;
    if (id == null) throw StateError('No signed-in user');
    final db = await database;
    final rows = await db.query(
      'user_preferences',
      where: 'user_id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) {
      await db.insert('user_preferences', {'user_id': id});
    }
    final preferences = rows.isEmpty ? <String, Object?>{} : rows.first;
    final user = await getUser(id);
    return {
      ...user,
      'phone': preferences['phone'],
      'profile_image': preferences['profile_image'],
      'currency': preferences['currency'] ?? 'INR',
      'theme': preferences['theme'] ?? 'Light',
      'notifications_enabled':
          (preferences['notifications_enabled'] as num?)?.toInt() ?? 1,
    };
  }

  static Future<void> saveProfile({
    required String name,
    required String email,
    required String? phone,
    required String? profileImage,
    required String currency,
    required String theme,
    required bool notificationsEnabled,
  }) async {
    final id = currentUserId;
    if (id == null) throw StateError('No signed-in user');
    final normalizedName = name.trim();
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedName.isEmpty || !normalizedEmail.contains('@')) {
      throw ArgumentError('Enter a name and a valid email address');
    }
    final db = await database;
    await db.transaction((txn) async {
      await txn.update(
        'users',
        {'name': normalizedName, 'email': normalizedEmail},
        where: 'id = ?',
        whereArgs: [id],
      );
      await txn.insert('user_preferences', {
        'user_id': id,
        'phone': phone?.trim().isEmpty == true ? null : phone?.trim(),
        'profile_image': profileImage,
        'currency': currency,
        'theme': theme,
        'notifications_enabled': notificationsEnabled ? 1 : 0,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });
    currentUser = await getUser(id);
  }

  static Future<void> setSession(Map<String, dynamic> user) async {
    currentUser = Map<String, dynamic>.from(user);
    await (await database).update('app_session', {
      'user_id': user['id'],
    }, where: 'id = 1');
  }

  static Future<void> _restoreSession() async {
    final db = await database;
    final sessions = await db.query('app_session', where: 'id = 1');
    if (sessions.isEmpty) return;
    final userId = sessions.first['user_id'];
    if (userId is int) {
      try {
        currentUser = await getUser(userId);
      } catch (_) {
        currentUser = null;
      }
    }
  }

  static Future<void> logout() async {
    currentUser = null;
    await (await database).update('app_session', {
      'user_id': null,
    }, where: 'id = 1');
  }

  static Future<int> insertTask(Map<String, dynamic> task) async =>
      (await database).insert('tasks', {...task, 'user_id': currentUserId});

  static Future<List<Map<String, dynamic>>> getTasks() async =>
      (await database).query(
        'tasks',
        where: 'user_id = ?',
        whereArgs: [currentUserId],
        orderBy: 'date DESC, id DESC',
      );

  static Future<Map<String, dynamic>?> getTaskById(int id) async {
    final rows = await (await database).query(
      'tasks',
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, currentUserId],
    );
    return rows.isEmpty ? null : rows.first;
  }

  static Future<int> updateTask(int id, Map<String, dynamic> task) async =>
      (await database).update(
        'tasks',
        task,
        where: 'id = ? AND user_id = ?',
        whereArgs: [id, currentUserId],
      );

  static Future<int> deleteTask(int id) async => (await database).delete(
    'tasks',
    where: 'id = ? AND user_id = ?',
    whereArgs: [id, currentUserId],
  );

  static Future<List<Map<String, dynamic>>> getBudgets(String month) async =>
      (await database).query(
        'budgets',
        where: 'month = ? AND user_id = ?',
        whereArgs: [month, currentUserId],
      );

  static Future<int> saveBudget({
    required String category,
    required double amount,
    required String month,
  }) async {
    final db = await database;
    return db.insert('budgets', {
      'user_id': currentUserId,
      'category': category,
      'amount': amount,
      'month': month,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<int> deleteBudget(int id) async => (await database).delete(
    'budgets',
    where: 'id = ? AND user_id = ?',
    whereArgs: [id, currentUserId],
  );

  static Future<List<Map<String, dynamic>>> getGoals() async =>
      (await database).query(
        'savings_goals',
        where: 'user_id = ?',
        whereArgs: [currentUserId],
        orderBy: 'id DESC',
      );

  static Future<int> insertGoal(Map<String, dynamic> goal) async =>
      (await database).insert('savings_goals', {
        ...goal,
        'user_id': currentUserId,
      });

  static Future<int> updateGoal(int id, Map<String, dynamic> goal) async =>
      (await database).update(
        'savings_goals',
        goal,
        where: 'id = ? AND user_id = ?',
        whereArgs: [id, currentUserId],
      );

  static Future<int> deleteGoal(int id) async => (await database).delete(
    'savings_goals',
    where: 'id = ? AND user_id = ?',
    whereArgs: [id, currentUserId],
  );
}
