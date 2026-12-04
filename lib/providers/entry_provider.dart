import 'package:flutter/foundation.dart';

import '../db/database_helper.dart';
import '../models/entry.dart';

class EntryProvider extends ChangeNotifier {
  List<Entry> _entries = [];
  List<Entry> get entries => _entries;

  double get total => _entries.fold(0.0, (sum, e) => sum + e.amount);

  Map<String, double> get categoryTotals {
    final map = <String, double>{};
    for (final e in _entries) {
      map[e.category] = (map[e.category] ?? 0) + e.amount;
    }
    return map;
  }

  Future<void> load() async {
    _entries = await DatabaseHelper.instance.getAll();
    notifyListeners();
  }

  Future<void> add(Entry e) async {
    await DatabaseHelper.instance.insert(e);
    await load();
  }

  Future<void> updateEntry(Entry e) async {
    await DatabaseHelper.instance.update(e);
    await load();
  }

  Future<void> remove(int id) async {
    _entries.removeWhere((e) => e.id == id); // update UI instantly
    notifyListeners();
    await DatabaseHelper.instance.delete(id);
  }
}
