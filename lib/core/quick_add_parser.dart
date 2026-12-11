import '../models/entry.dart';

/// Turns a short sentence like "lunch 120" or "bus 40 yesterday"
/// into an [Entry]. Returns null when no valid amount is found.
class QuickAddParser {
  QuickAddParser._();

  static const _categoryWords = <String, List<String>>{
    'Food': [
      'food', 'lunch', 'dinner', 'breakfast', 'tea', 'coffee', 'snack',
      'snacks', 'biryani', 'pizza', 'burger', 'meal', 'hotel', 'restaurant',
      'juice', 'milk', 'grocery', 'groceries', 'chai', 'dosa', 'idli',
    ],
    'Travel': [
      'bus', 'auto', 'taxi', 'uber', 'ola', 'cab', 'petrol', 'fuel', 'diesel',
      'train', 'flight', 'ticket', 'metro', 'travel', 'toll', 'parking',
    ],
    'Shopping': [
      'shirt', 'shoes', 'shopping', 'amazon', 'flipkart', 'dress', 'mall',
      'clothes', 'bag', 'watch', 'gift',
    ],
    'Bills': [
      'bill', 'rent', 'recharge', 'electricity', 'wifi', 'netflix', 'mobile',
      'emi', 'water', 'gas', 'internet', 'subscription',
    ],
    'Education': [
      'book', 'books', 'course', 'fees', 'fee', 'exam', 'college', 'pen',
      'notebook', 'tuition', 'class',
    ],
  };

  static Entry? parse(String input, {String defaultType = 'Home'}) {
    var text = input.trim();
    if (text.isEmpty) return null;

    // "1,200" -> "1200"
    text = text.replaceAllMapped(RegExp(r'(\d),(?=\d{3})'), (m) => m[1]!);

    final m = RegExp(r'\d+(?:\.\d{1,2})?').firstMatch(text);
    if (m == null) return null;
    final amount = double.tryParse(m.group(0)!);
    if (amount == null || amount <= 0 || amount > 10000000) return null;

    var rest = text.replaceRange(m.start, m.end, ' ');
    rest = rest.replaceAll(
      RegExp(r'₹|\brs\.?|\brupees?\b|\binr\b', caseSensitive: false),
      ' ',
    );

    // Date words
    var date = DateTime.now();
    if (RegExp(r'\byesterday\b', caseSensitive: false).hasMatch(rest)) {
      date = date.subtract(const Duration(days: 1));
    }
    rest = rest.replaceAll(
      RegExp(r'\b(yesterday|today)\b', caseSensitive: false),
      ' ',
    );

    // Home / Work
    var type = defaultType;
    if (RegExp(r'\b(office|work|client|meeting|project)\b',
        caseSensitive: false)
        .hasMatch(rest)) {
      type = 'Work';
    } else if (RegExp(r'\bhome\b', caseSensitive: false).hasMatch(rest)) {
      type = 'Home';
    }

    // Category
    final lower = rest.toLowerCase();
    var category = 'Other';
    for (final e in _categoryWords.entries) {
      if (e.value.any((w) => RegExp('\\b$w\\b').hasMatch(lower))) {
        category = e.key;
        break;
      }
    }

    // Title
    var title = rest
        .replaceAll(RegExp(r'\b(home|work)\b', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (title.length < 3) title = category;
    title = title[0].toUpperCase() + title.substring(1);
    if (title.length > 40) title = title.substring(0, 40);

    return Entry(
      title: title,
      amount: amount,
      category: category,
      type: type,
      date: date,
    );
  }
}