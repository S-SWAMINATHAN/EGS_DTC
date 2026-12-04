import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/entry_provider.dart';
import 'category_summary_screen.dart';
import 'entry_form_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<EntryProvider>();
    final fmt = DateFormat('dd MMM yyyy');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Task & Expense Tracker'),
        actions: [
          IconButton(
            icon: const Icon(Icons.pie_chart),
            tooltip: 'Category Summary',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CategorySummaryScreen()),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Summary card
          Card(
            margin: const EdgeInsets.all(12),
            color: Theme.of(context).colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Total Spent'),
                      Text(
                        'Rs. ${p.total.toStringAsFixed(2)}',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ],
                  ),
                  Text('${p.entries.length} entries'),
                ],
              ),
            ),
          ),
          // Scrollable entry list
          Expanded(
            child: p.entries.isEmpty
                ? const Center(child: Text('No entries yet. Tap + to add one.'))
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 90),
                    itemCount: p.entries.length,
                    itemBuilder: (context, i) {
                      final e = p.entries[i];
                      return Dismissible(
                        key: ValueKey(e.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          color: Colors.red,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        onDismissed: (_) => p.remove(e.id!),
                        child: Card(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          child: ListTile(
                            leading: CircleAvatar(child: Text(e.category[0])),
                            title: Text(e.title),
                            subtitle: Text(
                              '${e.category} - ${fmt.format(e.date)}',
                            ),
                            trailing: Text(
                              'Rs. ${e.amount.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => EntryFormScreen(entry: e),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('Add'),
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const EntryFormScreen()),
        ),
      ),
    );
  }
}
