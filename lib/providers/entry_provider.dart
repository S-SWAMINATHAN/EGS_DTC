import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../db/database_helper.dart';
import '../models/entry.dart';

class EntryProvider extends ChangeNotifier {
  List<Entry> _entries = [];
  String _owner = '';
  bool _loading = false;
  bool _disposed = false;
  String? _error;
  double _budget = 0;

  List<Entry> get entries => _entries;
  bool get loading => _loading;
  String? get error => _error;

  /// Monthly budget of the logged-in user (0 = not set).
  double get budget => _budget;

  /// Total spent in the current calendar month (Home + Work).
  double get monthSpent {
    final now = DateTime.now();
    return _entries
        .where((e) => e.date.year == now.year && e.date.month == now.month)
        .fold(0.0, (sum, e) => sum + e.amount);
  }

  double get total => totalOf(null);

  Map<String, double> get categoryTotals => categoryTotalsOf(null);

  List<Entry> byType(String type) =>
      _entries.where((e) => e.type == type).toList();

  double totalOf(String? type) => _entries
      .where((e) => type == null || e.type == type)
      .fold(0.0, (sum, e) => sum + e.amount);

  Map<String, double> categoryTotalsOf(String? type) {
    final map = <String, double>{};
    for (final e in _entries) {
      if (type != null && e.type != type) continue;
      map[e.category] = (map[e.category] ?? 0) + e.amount;
    }
    return map;
  }

  /// Called when the logged-in user changes.
  void setUser(String? username) {
    final next = username ?? '';
    if (next == _owner) return;
    _owner = next;
    _entries = [];
    _error = null;
    _budget = 0;
    if (next.isNotEmpty) {
      load();
      _loadBudget();
    }
  }

  Future<void> _loadBudget() async {
    final owner = _owner;
    final prefs = await SharedPreferences.getInstance();
    if (_disposed || owner != _owner) return;
    _budget = prefs.getDouble('budget_$owner') ?? 0;
    notifyListeners();
  }

  /// Pass 0 to remove the budget.
  Future<void> setBudget(double value) async {
    _budget = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('budget_$_owner', value);
  }

  /// [silent] = true refreshes the list without showing the loading spinner.
  Future<void> load({bool silent = false}) async {
    if (_disposed) return;
    final owner = _owner;
    if (!silent) {
      _loading = true; // no notify here: may run during a build
      _error = null;
    }
    try {
      final rows = await DatabaseHelper.instance.getAll(owner);
      if (_disposed || owner != _owner) return;
      _entries = rows;
      _error = null;
    } catch (e) {
      if (_disposed || owner != _owner) return;
      _error = 'Could not load your expenses.';
      if (kDebugMode) debugPrint('load error: $e');
    }
    _loading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> add(Entry e) async {
    await DatabaseHelper.instance.insert(e.copyWith(owner: _owner));
    await load(silent: true);
  }

  Future<void> updateEntry(Entry e) async {
    await DatabaseHelper.instance.update(e.copyWith(owner: _owner));
    await load(silent: true);
  }

  /// Deletes every expense of the logged-in user.
  Future<void> clearAll() async {
    final ids = _entries.map((e) => e.id).whereType<int>().toList();
    _entries = [];
    notifyListeners();
    for (final id in ids) {
      await DatabaseHelper.instance.delete(id);
    }
  }

  Future<void> remove(int id) async {
    _entries.removeWhere((e) => e.id == id); // update UI instantly
    notifyListeners();
    await DatabaseHelper.instance.delete(id);
  }

  @visibleForTesting
  void setEntriesForTesting(List<Entry> entries) {
    _entries = List<Entry>.of(entries);
    notifyListeners();
  }

  @visibleForTesting
  void replaceEntryForTesting(Entry oldEntry, Entry newEntry) {
    final index = _entries.indexWhere((e) => e.id == oldEntry.id);
    if (index >= 0) {
      _entries[index] = newEntry;
    } else {
      _entries.add(newEntry);
    }
    notifyListeners();
  }

  @visibleForTesting
  void removeForTesting(int id) {
    _entries.removeWhere((e) => e.id == id);
    notifyListeners();
  }
}
