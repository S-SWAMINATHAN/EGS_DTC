import 'package:flutter_test/flutter_test.dart';
import 'package:personal_task_expense_tracker/core/quick_add_parser.dart';

void main() {
  test('cab to office 300 parses as a 300 work expense', () {
    final result = QuickAddParser.parseDetailed('cab to office 300');

    expect(result.entry, isNotNull);
    expect(result.entry!.amount, 300);
    expect(result.entry!.type, 'Work');
    expect(result.entry!.title, 'Cab to office');
  });

  test('14-12-2026 is parsed as an explicit date', () {
    final result =
        QuickAddParser.parseDetailed('lunch 120 14-12-2026', defaultType: 'Home');

    expect(result.entry, isNotNull);
    expect(result.entry!.date.year, 2026);
    expect(result.entry!.date.month, 12);
    expect(result.entry!.date.day, 14);
  });
}
