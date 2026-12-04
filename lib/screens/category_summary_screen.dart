import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/entry_provider.dart';

class CategorySummaryScreen extends StatelessWidget {
  const CategorySummaryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<EntryProvider>();
    final totals = p.categoryTotals;
    final grand = p.total;
    final keys = totals.keys.toList()
      ..sort((a, b) => totals[b]!.compareTo(totals[a]!));

    return Scaffold(
      appBar: AppBar(title: const Text('Category Summary')),
      body: keys.isEmpty
          ? const Center(child: Text('No data yet'))
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: keys.length,
              itemBuilder: (context, i) {
                final c = keys[i];
                final v = totals[c]!;
                final ratio = grand == 0 ? 0.0 : v / grand;
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              c,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text('Rs. ${v.toStringAsFixed(2)}'),
                          ],
                        ),
                        const SizedBox(height: 8),
                        LinearProgressIndicator(value: ratio, minHeight: 8),
                        const SizedBox(height: 4),
                        Text('${(ratio * 100).toStringAsFixed(1)}% of total'),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
