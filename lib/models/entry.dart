class Entry {
  final int? id;
  final String title;
  final double amount;
  final String category;
  final String type; // 'Home' or 'Work'
  final DateTime date;
  final String owner;

  Entry({
    this.id,
    required this.title,
    required this.amount,
    required this.category,
    this.type = 'Home',
    required this.date,
    this.owner = '',
  });

  Entry copyWith({String? owner}) => Entry(
    id: id,
    title: title,
    amount: amount,
    category: category,
    type: type,
    date: date,
    owner: owner ?? this.owner,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'amount': amount,
    'category': category,
    'type': type,
    'owner': owner,
    'date': date.toIso8601String(),
  };

  factory Entry.fromMap(Map<String, dynamic> m) => Entry(
    id: m['id'] as int?,
    title: m['title'] as String,
    amount: (m['amount'] as num).toDouble(),
    category: m['category'] as String,
    type: (m['type'] as String?) ?? 'Home',
    owner: (m['owner'] as String?) ?? '',
    date: DateTime.parse(m['date'] as String),
  );
}
