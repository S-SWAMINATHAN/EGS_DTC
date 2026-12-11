import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Persistent coin wallet for the reward system.
///
/// Uses its own small SQLite file (`expenseflow_rewards.db`) so the existing
/// ExpenseFlow database and its records are never migrated or touched.
/// Widgets listen to it (ChangeNotifier) so the balance updates instantly.
class CoinStore extends ChangeNotifier {
  CoinStore._();
  static final CoinStore instance = CoinStore._();

  /// Coins granted for each NEW transaction (edits never award coins).
  static const int coinsPerTransaction = 10;

  Database? _db;
  int _balance = 0;
  bool _loaded = false;
  int? _userId;

  int get balance => _balance;
  bool get loaded => _loaded;

  Future<Database> _open() async {
    final existing = _db;
    if (existing != null) return existing;
    final dir = await getDatabasesPath();
    final db = await openDatabase(
      p.join(dir, 'expenseflow_rewards.db'),
      version: 2,
      onCreate: (db, _) async {
        await db.execute(
          'CREATE TABLE coin_wallet('
          'id INTEGER PRIMARY KEY CHECK (id = 1), '
          'balance INTEGER NOT NULL)',
        );
        await db.insert('coin_wallet', {'id': 1, 'balance': 0});
        await db.execute(
          'CREATE TABLE coin_user_wallet('
          'user_id INTEGER PRIMARY KEY, '
          'balance INTEGER NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE coin_ledger('
          'id INTEGER PRIMARY KEY AUTOINCREMENT, '
          'coins INTEGER NOT NULL, '
          'reason TEXT NOT NULL, '
          'created_at TEXT NOT NULL)',
        );
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            'CREATE TABLE IF NOT EXISTS coin_user_wallet('
            'user_id INTEGER PRIMARY KEY, '
            'balance INTEGER NOT NULL)',
          );
        }
      },
    );
    _db = db;
    return db;
  }

  Future<int> _readBalance(DatabaseExecutor db) async {
    if (_userId != null) {
      final rows = await db.query(
        'coin_user_wallet',
        columns: ['balance'],
        where: 'user_id = ?',
        whereArgs: [_userId],
      );
      return rows.isEmpty ? 0 : (rows.first['balance'] as num).toInt();
    }
    final rows = await db.query(
      'coin_wallet',
      columns: ['balance'],
      where: 'id = 1',
    );
    return rows.isEmpty ? 0 : (rows.first['balance'] as num).toInt();
  }

  /// Loads the saved balance. Safe to call repeatedly; never throws.
  Future<void> setUser(int? userId) async {
    _userId = userId;
    await load();
  }

  Future<void> load() async {
    try {
      final db = await _open();
      if (_userId != null) {
        await db.insert(
          'coin_user_wallet',
          {'user_id': _userId, 'balance': 0},
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
      final value = await _readBalance(db);
      if (!_loaded || value != _balance) {
        _balance = value;
        _loaded = true;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('CoinStore.load failed: $e');
    }
  }

  /// Adds [coins] atomically and returns the new balance.
  /// Throws if the write fails, so callers never show a reward that was not saved.
  Future<int> award(int coins, {String reason = 'New transaction'}) async {
    if (coins <= 0) return _balance;
    final db = await _open();
    final newBalance = await db.transaction<int>((txn) async {
      if (_userId == null) {
        await txn.rawUpdate(
          'UPDATE coin_wallet SET balance = balance + ? WHERE id = 1',
          [coins],
        );
      } else {
        await txn.insert(
          'coin_user_wallet',
          {'user_id': _userId, 'balance': coins},
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
        await txn.rawUpdate(
          'UPDATE coin_user_wallet SET balance = balance + ? WHERE user_id = ?',
          [coins, _userId],
        );
      }
      await txn.insert('coin_ledger', {
        'coins': coins,
        'reason': reason,
        'created_at': DateTime.now().toIso8601String(),
      });
      return _readBalance(txn);
    });
    _balance = newBalance;
    _loaded = true;
    notifyListeners();
    return newBalance;
  }
}