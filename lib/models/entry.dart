class Entry {
  final int? id;
  final String title;
  final double amount;
  final String category;
  final DateTime date;

  Entry({
    this.id,
    required this.title,
    required this.amount,
    required this.category,
    required this.date,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'amount': amount,
    'category': category,
    'date': date.toIso8601String(),
  };

  factory Entry.fromMap(Map<String, dynamic> m) => Entry(
    id: m['id'] as int?,
    title: m['title'] as String,
    amount: (m['amount'] as num).toDouble(),
    category: m['category'] as String,
    date: DateTime.parse(m['date'] as String),
  );
}
