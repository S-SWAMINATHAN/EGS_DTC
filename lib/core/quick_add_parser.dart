import '../models/entry.dart';

/// Result of parsing a quick-add sentence.
class QuickAddResult {
  final Entry? entry;
  final String? error;
  const QuickAddResult.ok(Entry this.entry) : error = null;
  const QuickAddResult.fail(String this.error) : entry = null;
}

class _DateHit {
  final DateTime? date; // null = the text looked like a date but is invalid
  final String rest; // the sentence without the date text
  const _DateHit(this.date, this.rest);
}

/// Turns a short sentence like "lunch 120", "bus 40 yesterday" or
/// "ice cream 120 14-12-2026" into an [Entry].
///
/// Supported dates: today (default), yesterday, 14-12-2026, 14/12/2026,
/// 14.12.2026, 14-12-26, 14-12 (this year), 14 dec, 14 dec 2026, dec 14.
class QuickAddParser {
  QuickAddParser._();

  static const _months = [
    'jan',
    'feb',
    'mar',
    'apr',
    'may',
    'jun',
    'jul',
    'aug',
    'sep',
    'oct',
    'nov',
    'dec',
  ];

  static const _mon =
      r'(january|jan|february|feb|march|mar|april|apr|may|june|jun|july|jul|august|aug|september|sept|sep|october|oct|november|nov|december|dec)';

  static const _categoryWords = <String, List<String>>{
    'Food': [
      'food',
      'lunch',
      'dinner',
      'breakfast',
      'tea',
      'coffee',
      'snack',
      'snacks',
      'biryani',
      'pizza',
      'burger',
      'meal',
      'hotel',
      'restaurant',
      'juice',
      'milk',
      'grocery',
      'groceries',
      'chai',
      'dosa',
      'idli',
    ],
    'Travel': [
      'bus',
      'auto',
      'taxi',
      'uber',
      'ola',
      'cab',
      'petrol',
      'fuel',
      'diesel',
      'train',
      'flight',
      'ticket',
      'metro',
      'travel',
      'toll',
      'parking',
    ],
    'Shopping': [
      'shirt',
      'shoes',
      'shopping',
      'amazon',
      'flipkart',
      'dress',
      'mall',
      'clothes',
      'bag',
      'watch',
      'gift',
    ],
    'Bills': [
      'bill',
      'rent',
      'recharge',
      'electricity',
      'wifi',
      'netflix',
      'mobile',
      'emi',
      'water',
      'gas',
      'internet',
      'subscription',
    ],
    'Education': [
      'book',
      'books',
      'course',
      'fees',
      'fee',
      'exam',
      'college',
      'pen',
      'notebook',
      'tuition',
      'class',
    ],
  };

  /// Keywords for the separate Work categories (checked in this order).
  static const _workCategoryWords = <String, List<String>>{
    'Commute': [
      'bus',
      'auto',
      'taxi',
      'uber',
      'ola',
      'cab',
      'petrol',
      'fuel',
      'diesel',
      'train',
      'flight',
      'ticket',
      'metro',
      'travel',
      'toll',
      'parking',
    ],
    'Equipment': [
      'laptop',
      'mouse',
      'keyboard',
      'monitor',
      'software',
      'license',
      'subscription',
      'hosting',
      'domain',
      'charger',
    ],
    'Supplies': [
      'supplies',
      'stationery',
      'printer',
      'paper',
      'pen',
      'notebook',
      'ink',
      'files',
      'folder',
    ],
    'Training': [
      'course',
      'training',
      'workshop',
      'certification',
      'exam',
      'seminar',
      'book',
      'books',
      'class',
    ],
    'Meetings': [
      'meeting',
      'client',
      'conference',
      'lunch',
      'dinner',
      'tea',
      'coffee',
      'snacks',
      'breakfast',
      'food',
      'biryani',
      'meal',
    ],
  };

  static Entry? parse(String input, {String defaultType = 'Home'}) =>
      parseDetailed(input, defaultType: defaultType).entry;

  static QuickAddResult parseDetailed(
    String input, {
    String defaultType = 'Home',
  }) {
    var text = input.trim();
    if (text.isEmpty) {
      return const QuickAddResult.fail('Type something like "lunch 120"');
    }

    // "1,200" -> "1200"
    text = text.replaceAllMapped(RegExp(r'(\d),(?=\d{3})'), (m) => m[1]!);

    final now = DateTime.now();

    // 1) Explicit date (taken out first so its digits are not the amount)
    DateTime? date;
    var hasExplicitDate = false;
    final hit = _extractDate(text, now);
    if (hit != null) {
      if (hit.date == null) {
        return const QuickAddResult.fail(
          'That date is not valid. Use dd-mm-yyyy, e.g. 14-12-2026',
        );
      }
      date = hit.date;
      text = hit.rest;
      hasExplicitDate = true;
    }

    // 2) Amount
    final m = RegExp(r'\d+(?:\.\d{1,2})?').firstMatch(text);
    if (m == null) {
      return const QuickAddResult.fail('Include an amount, e.g. "lunch 120"');
    }
    final amount = double.tryParse(m.group(0)!);
    if (amount == null || amount <= 0 || amount > 10000000) {
      return const QuickAddResult.fail(
        'Amount must be between 1 and 1,00,00,000',
      );
    }

    var rest = text.replaceRange(m.start, m.end, ' ');
    rest = rest.replaceAll(
      RegExp(r'₹|\brs\.?|\brupees?\b|\binr\b', caseSensitive: false),
      ' ',
    );

    // 3) yesterday / today words (only when no explicit date was typed)
    var finalDate = date ?? now;
    if (!hasExplicitDate &&
        RegExp(r'\byesterday\b', caseSensitive: false).hasMatch(rest)) {
      finalDate = now.subtract(const Duration(days: 1));
    }
    rest = rest.replaceAll(
      RegExp(r'\b(yesterday|today)\b', caseSensitive: false),
      ' ',
    );
    if (hasExplicitDate) {
      rest = rest.replaceAll(
        RegExp(r'\b(on|date|dated)\b', caseSensitive: false),
        ' ',
      );
    }

    // 4) Home / Work
    var type = defaultType;
    if (RegExp(
      r'\b(office|work|client|meeting|project|laptop|stationery|printer|software|workshop|conference|seminar)\b',
      caseSensitive: false,
    ).hasMatch(rest)) {
      type = 'Work';
    } else if (RegExp(r'\bhome\b', caseSensitive: false).hasMatch(rest)) {
      type = 'Home';
    }

    // 5) Category
    final lower = rest.toLowerCase();
    var category = 'Other';
    final words = type == 'Work' ? _workCategoryWords : _categoryWords;
    for (final e in words.entries) {
      if (e.value.any((w) => RegExp('\\b$w\\b').hasMatch(lower))) {
        category = e.key;
        break;
      }
    }

    // 6) Title
    var title = rest
        .replaceAll(RegExp(r'\b(home|work)\b', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (title.length < 3) title = category;
    title = title[0].toUpperCase() + title.substring(1);
    if (title.length > 40) title = title.substring(0, 40);

    return QuickAddResult.ok(
      Entry(
        title: title,
        amount: amount,
        category: category,
        type: type,
        date: finalDate,
      ),
    );
  }

  // ---- date helpers ----

  static _DateHit? _extractDate(String text, DateTime now) {
    // 14-12-2026, 14/12/2026, 14.12.2026, 14-12-26
    var m = RegExp(r'\b(\d{1,2})[-/.](\d{1,2})[-/.](\d{4}|\d{2})\b')
        .firstMatch(text);
    if (m != null) {
      var y = int.parse(m[3]!);
      if (y < 100) y += 2000;
      return _hit(text, m, y, int.parse(m[2]!), int.parse(m[1]!), now);
    }

    // 14-12 or 14/12 (this year)
    m = RegExp(r'\b(\d{1,2})[-/](\d{1,2})\b').firstMatch(text);
    if (m != null) {
      return _hit(text, m, now.year, int.parse(m[2]!), int.parse(m[1]!), now);
    }

    // 14 dec, 14th december 2026
    m = RegExp(
      r'\b(\d{1,2})(?:st|nd|rd|th)?\s+' + _mon + r'\b\.?(?:\s+(\d{4}))?\b',
      caseSensitive: false,
    ).firstMatch(text);
    if (m != null) {
      final y = m[3] == null ? now.year : int.parse(m[3]!);
      final mo = _months.indexOf(m[2]!.toLowerCase().substring(0, 3)) + 1;
      return _hit(text, m, y, mo, int.parse(m[1]!), now);
    }

    // dec 14, december 14 2026
    m = RegExp(
      r'\b' + _mon + r'\b\.?\s+(\d{1,2})(?:st|nd|rd|th)?(?:,?\s+(\d{4}))?\b',
      caseSensitive: false,
    ).firstMatch(text);
    if (m != null) {
      final y = m[3] == null ? now.year : int.parse(m[3]!);
      final mo = _months.indexOf(m[1]!.toLowerCase().substring(0, 3)) + 1;
      return _hit(text, m, y, mo, int.parse(m[2]!), now);
    }

    return null;
  }

  static _DateHit _hit(
    String text,
    RegExpMatch m,
    int y,
    int mo,
    int d,
    DateTime now,
  ) {
    final rest = text.replaceRange(m.start, m.end, ' ');
    DateTime? date;
    if (mo >= 1 && mo <= 12 && d >= 1 && d <= 31) {
      // keep the current time so entries of the same day stay in order
      final c = DateTime(y, mo, d, now.hour, now.minute, now.second);
      if (c.month == mo && c.day == d) date = c;
    }
    return _DateHit(date, rest);
  }
}
