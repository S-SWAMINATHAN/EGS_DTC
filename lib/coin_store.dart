import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class RewardCoupon {
  const RewardCoupon({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.code,
    required this.coins,
    required this.validUntil,
  });

  final String id;
  final String name;
  final String category;
  final String description;
  final String code;
  final int coins;
  final DateTime validUntil;

  bool get isValid => DateTime.now().isBefore(validUntil);

  static final catalogue = <RewardCoupon>[
    RewardCoupon(
      id: 'sample-shopping',
      name: 'Shopping sample coupon',
      category: 'Shopping',
      description: 'Sample offer for testing the in-app redemption flow.',
      code: 'SAMPLE-SHOP-10',
      coins: 50,
      validUntil: DateTime(2028, 1, 1),
    ),
    RewardCoupon(
      id: 'sample-food',
      name: 'Food sample coupon',
      category: 'Food',
      description: 'Sample offer for testing the in-app redemption flow.',
      code: 'SAMPLE-FOOD-10',
      coins: 40,
      validUntil: DateTime(2028, 1, 1),
    ),
    RewardCoupon(
      id: 'sample-entertainment',
      name: 'Entertainment sample coupon',
      category: 'Entertainment',
      description: 'Sample offer for testing the in-app redemption flow.',
      code: 'SAMPLE-FUN-10',
      coins: 60,
      validUntil: DateTime(2028, 1, 1),
    ),
    RewardCoupon(
      id: 'sample-lifestyle',
      name: 'Lifestyle sample coupon',
      category: 'Lifestyle',
      description: 'Sample offer for testing the in-app redemption flow.',
      code: 'SAMPLE-LIFE-10',
      coins: 75,
      validUntil: DateTime(2028, 1, 1),
    ),
    RewardCoupon(
      id: 'sample-online',
      name: 'Online services sample coupon',
      category: 'Online services',
      description: 'Sample offer for testing the in-app redemption flow.',
      code: 'SAMPLE-ONLINE-10',
      coins: 80,
      validUntil: DateTime(2028, 1, 1),
    ),
  ];
}

class CoinAward {
  const CoinAward({required this.earned, required this.balance});

  final bool earned;
  final int balance;
}

/// Persistent, user-scoped reward wallet and redemption ledger.
class CoinStore extends ChangeNotifier {
  CoinStore._();
  static final CoinStore instance = CoinStore._();

  static const int coinsPerTransaction = 10;

  Database? _db;
  int _balance = 0;
  int _totalEarned = 0;
  int _totalRedeemed = 0;
  bool _loaded = false;
  int? _userId;
  List<Map<String, Object?>> _history = const [];
  List<Map<String, Object?>> _redemptions = const [];

  int get balance => _balance;
  int get totalEarned => _totalEarned;
  int get totalRedeemed => _totalRedeemed;
  bool get loaded => _loaded;
  List<Map<String, Object?>> get history => List.unmodifiable(_history);
  List<Map<String, Object?>> get redemptions => List.unmodifiable(_redemptions);

  Future<Database> _open() async {
    final existing = _db;
    if (existing != null) return existing;
    final dir = await getDatabasesPath();
    final db = await openDatabase(
      p.join(dir, 'expenseflow_rewards.db'),
      version: 3,
      onCreate: (db, _) async {
        await db.execute(
          'CREATE TABLE coin_wallet('
          'id INTEGER PRIMARY KEY CHECK (id = 1), '
          'balance INTEGER NOT NULL)',
        );
        await db.insert('coin_wallet', {'id': 1, 'balance': 0});
        await db.execute(
          'CREATE TABLE coin_user_wallet('
          'user_id INTEGER PRIMARY KEY, balance INTEGER NOT NULL)',
        );
        await _createRewardTables(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            'CREATE TABLE IF NOT EXISTS coin_user_wallet('
            'user_id INTEGER PRIMARY KEY, balance INTEGER NOT NULL)',
          );
        }
        if (oldVersion < 3) {
          await db.execute(
            'ALTER TABLE coin_ledger ADD COLUMN user_id INTEGER',
          );
          await db.execute(
            'ALTER TABLE coin_ledger ADD COLUMN transaction_id INTEGER',
          );
          await _createRedemptionsTable(db);
          await db.execute(
            'CREATE UNIQUE INDEX IF NOT EXISTS coin_award_once '
            'ON coin_ledger(user_id, transaction_id) '
            'WHERE transaction_id IS NOT NULL',
          );
        }
      },
    );
    _db = db;
    return db;
  }

  static Future<void> _createRewardTables(DatabaseExecutor db) async {
    await db.execute(
      'CREATE TABLE coin_ledger('
      'id INTEGER PRIMARY KEY AUTOINCREMENT, '
      'user_id INTEGER NOT NULL, '
      'transaction_id INTEGER, '
      'coins INTEGER NOT NULL, '
      'reason TEXT NOT NULL, '
      'created_at TEXT NOT NULL)',
    );
    await db.execute(
      'CREATE UNIQUE INDEX coin_award_once '
      'ON coin_ledger(user_id, transaction_id) '
      'WHERE transaction_id IS NOT NULL',
    );
    await _createRedemptionsTable(db);
  }

  static Future<void> _createRedemptionsTable(DatabaseExecutor db) async {
    await db.execute(
      'CREATE TABLE IF NOT EXISTS reward_redemptions('
      'id INTEGER PRIMARY KEY AUTOINCREMENT, '
      'user_id INTEGER NOT NULL, '
      'coupon_id TEXT NOT NULL, '
      'coupon_name TEXT NOT NULL, '
      'coupon_code TEXT NOT NULL, '
      'coins INTEGER NOT NULL, '
      'status TEXT NOT NULL, '
      'created_at TEXT NOT NULL)',
    );
  }

  Future<int> _readBalance(DatabaseExecutor db) async {
    final rows = await db.query(
      'coin_user_wallet',
      columns: ['balance'],
      where: 'user_id = ?',
      whereArgs: [_userId],
      limit: 1,
    );
    return rows.isEmpty ? 0 : (rows.first['balance'] as num).toInt();
  }

  Future<void> setUser(int? userId) async {
    _userId = userId;
    await load();
  }

  Future<void> load() async {
    try {
      final db = await _open();
      if (_userId == null) {
        _balance = 0;
        _totalEarned = 0;
        _totalRedeemed = 0;
        _history = const [];
        _redemptions = const [];
      } else {
        await db.insert('coin_user_wallet', {
          'user_id': _userId,
          'balance': 0,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
        _balance = await _readBalance(db);
        final totals = await db.rawQuery(
          'SELECT '
          "COALESCE(SUM(CASE WHEN coins > 0 AND reason = 'New transaction' "
          'THEN coins ELSE 0 END), 0) AS earned, '
          'COALESCE(SUM(CASE WHEN coins < 0 THEN -coins ELSE 0 END), 0) AS redeemed '
          'FROM coin_ledger WHERE user_id = ?',
          [_userId],
        );
        _totalEarned = (totals.first['earned'] as num).toInt();
        _totalRedeemed = (totals.first['redeemed'] as num).toInt();
        _history = await db.query(
          'coin_ledger',
          where: 'user_id = ?',
          whereArgs: [_userId],
          orderBy: 'created_at DESC, id DESC',
          limit: 100,
        );
        _redemptions = await db.query(
          'reward_redemptions',
          where: 'user_id = ?',
          whereArgs: [_userId],
          orderBy: 'created_at DESC, id DESC',
          limit: 100,
        );
      }
      _loaded = true;
      notifyListeners();
    } catch (e) {
      debugPrint('CoinStore.load failed: $e');
    }
  }

  Future<CoinAward> awardForTransaction(int transactionId) async {
    final userId = _userId;
    if (userId == null) throw StateError('Sign in before earning reward coins');
    final db = await _open();
    final award = await db.transaction<CoinAward>((txn) async {
      await txn.insert('coin_user_wallet', {
        'user_id': userId,
        'balance': 0,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
      final existing = await txn.query(
        'coin_ledger',
        columns: ['id'],
        where: 'user_id = ? AND transaction_id = ?',
        whereArgs: [userId, transactionId],
        limit: 1,
      );
      if (existing.isNotEmpty) {
        return CoinAward(earned: false, balance: await _readBalance(txn));
      }
      await txn.insert('coin_ledger', {
        'user_id': userId,
        'transaction_id': transactionId,
        'coins': coinsPerTransaction,
        'reason': 'New transaction',
        'created_at': DateTime.now().toIso8601String(),
      });
      await txn.rawUpdate(
        'UPDATE coin_user_wallet SET balance = balance + ? WHERE user_id = ?',
        [coinsPerTransaction, userId],
      );
      return CoinAward(earned: true, balance: await _readBalance(txn));
    });
    await load();
    return award;
  }

  Future<void> redeem(RewardCoupon requestedCoupon) async {
    final userId = _userId;
    if (userId == null) throw StateError('Sign in before redeeming coupons');
    final matches = RewardCoupon.catalogue.where(
      (item) => item.id == requestedCoupon.id,
    );
    final coupon = matches.isEmpty ? null : matches.first;
    if (coupon == null || !coupon.isValid) {
      throw StateError('This sample coupon is no longer available');
    }
    final db = await _open();
    await db.transaction((txn) async {
      final updated = await txn.rawUpdate(
        'UPDATE coin_user_wallet SET balance = balance - ? '
        'WHERE user_id = ? AND balance >= ?',
        [coupon.coins, userId, coupon.coins],
      );
      if (updated != 1) throw StateError('You do not have enough coins');
      final now = DateTime.now().toIso8601String();
      await txn.insert('reward_redemptions', {
        'user_id': userId,
        'coupon_id': coupon.id,
        'coupon_name': coupon.name,
        'coupon_code': coupon.code,
        'coins': coupon.coins,
        'status': 'redeemed',
        'created_at': now,
      });
      await txn.insert('coin_ledger', {
        'user_id': userId,
        'transaction_id': null,
        'coins': -coupon.coins,
        'reason': 'Redeemed ${coupon.name}',
        'created_at': now,
      });
    });
    await load();
  }

  Future<void> cancelRedemption(int redemptionId) async {
    final userId = _userId;
    if (userId == null) throw StateError('Sign in to manage redemptions');
    final db = await _open();
    await db.transaction((txn) async {
      final rows = await txn.query(
        'reward_redemptions',
        where: 'id = ? AND user_id = ? AND status = ?',
        whereArgs: [redemptionId, userId, 'redeemed'],
        limit: 1,
      );
      if (rows.isEmpty) throw StateError('This redemption is not refundable');
      final redemption = rows.first;
      await txn.update(
        'reward_redemptions',
        {'status': 'cancelled'},
        where: 'id = ? AND user_id = ?',
        whereArgs: [redemptionId, userId],
      );
      await txn.rawUpdate(
        'UPDATE coin_user_wallet SET balance = balance + ? WHERE user_id = ?',
        [redemption['coins'], userId],
      );
      await txn.insert('coin_ledger', {
        'user_id': userId,
        'transaction_id': null,
        'coins': redemption['coins'],
        'reason': 'Refund for ${redemption['coupon_name']}',
        'created_at': DateTime.now().toIso8601String(),
      });
    });
    await load();
  }
}
