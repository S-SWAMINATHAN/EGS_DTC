import 'package:flutter/foundation.dart';

import '../db/database_helper.dart';
import '../models/entry.dart';

class EntryProvider extends ChangeNotifier {
  List<Entry> _entries = [];
  String _owner = '';

  List<Entry> get entries => _entries;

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
    if (next.isNotEmpty) load();
  }

  Future<void> load() async {
    final owner = _owner;
    final rows = await DatabaseHelper.instance.getAll(owner);
    if (owner != _owner) return; // user changed while loading
    _entries = rows;
    notifyListeners();
  }

  Future<void> add(Entry e) async {
    await DatabaseHelper.instance.insert(e.copyWith(owner: _owner));
    await load();
  }

  Future<void> updateEntry(Entry e) async {
    await DatabaseHelper.instance.update(e.copyWith(owner: _owner));
    await load();
  }

  Future<void> remove(int id) async {
    _entries.removeWhere((e) => e.id == id); // update UI instantly
    notifyListeners();
    await DatabaseHelper.instance.delete(id);
  }
}
