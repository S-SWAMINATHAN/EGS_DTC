import 'package:expenseflow/transaction_totals.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final monthStart = DateTime(2025, 8);
  final monthEnd = DateTime(2025, 9);

  Map<String, dynamic> transaction({
    required int id,
    required String type,
    required num amount,
    required String date,
  }) => {'id': id, 'type': type, 'amount': amount, 'date': date};

  test('income aggregation includes each saved income row once', () {
    final records = [
      transaction(id: 1, type: 'Income', amount: 24000, date: '2025-07-05'),
      transaction(id: 2, type: 'Income', amount: 8000, date: '2025-08-05'),
      transaction(id: 3, type: 'Expense', amount: 3000, date: '2025-08-06'),
      transaction(id: 4, type: 'Income', amount: 8000, date: '2025-08-05'),
    ];

    expect(TransactionTotals.sum(records, type: 'Income'), 40000);
    expect(
      TransactionTotals.sum(
        records,
        type: 'Income',
        startInclusive: monthStart,
        endExclusive: monthEnd,
      ),
      16000,
    );
  });

  test('expense aggregation counts only valid Expense rows', () {
    final records = [
      transaction(id: 1, type: 'Expense', amount: 6000, date: '2025-07-31'),
      transaction(id: 2, type: 'Expense', amount: 3000, date: '2025-08-06'),
      transaction(id: 3, type: 'Income', amount: 8000, date: '2025-08-05'),
      transaction(id: 4, type: 'Transfer', amount: 500, date: '2025-08-07'),
    ];

    expect(TransactionTotals.sum(records, type: 'Expense'), 9000);
    expect(
      TransactionTotals.sum(
        records,
        type: 'Expense',
        startInclusive: monthStart,
        endExclusive: monthEnd,
      ),
      3000,
    );
  });

  test('lifetime balance and selected month use matching date scopes', () {
    final records = [
      transaction(id: 1, type: 'Income', amount: 24000, date: '2025-07-05'),
      transaction(id: 2, type: 'Expense', amount: 6000, date: '2025-07-31'),
      transaction(id: 3, type: 'Income', amount: 8000, date: '2025-08-05'),
      transaction(id: 4, type: 'Expense', amount: 3000, date: '2025-08-06'),
      transaction(id: 5, type: 'Income', amount: 2000, date: '2025-09-01'),
    ];
    final totalIncome = TransactionTotals.sum(records, type: 'Income');
    final totalExpense = TransactionTotals.sum(records, type: 'Expense');
    final monthlyIncome = TransactionTotals.sum(
      records,
      type: 'Income',
      startInclusive: monthStart,
      endExclusive: monthEnd,
    );
    final monthlyExpense = TransactionTotals.sum(
      records,
      type: 'Expense',
      startInclusive: monthStart,
      endExclusive: monthEnd,
    );

    expect(totalIncome - totalExpense, 25000);
    expect(monthlyIncome, 8000);
    expect(monthlyExpense, 3000);
    expect(monthlyIncome - monthlyExpense, 5000);
  });

  test('monthly filtering excludes invalid dates and month boundaries', () {
    final records = [
      transaction(id: 1, type: 'Income', amount: 100, date: '2025-07-31'),
      transaction(id: 2, type: 'Income', amount: 200, date: '2025-08-01'),
      transaction(id: 3, type: 'Income', amount: 300, date: 'not-a-date'),
      transaction(id: 4, type: 'Expense', amount: 400, date: '2025-08-31'),
      transaction(id: 5, type: 'Expense', amount: 500, date: '2025-09-01'),
    ];

    expect(
      TransactionTotals.sum(
        records,
        type: 'Income',
        startInclusive: monthStart,
        endExclusive: monthEnd,
      ),
      200,
    );
    expect(
      TransactionTotals.sum(
        records,
        type: 'Expense',
        startInclusive: monthStart,
        endExclusive: monthEnd,
      ),
      400,
    );
  });

  test('totals reflect edited and deleted database rows', () {
    final records = [
      transaction(id: 1, type: 'Income', amount: 100, date: '2025-08-10'),
      transaction(id: 2, type: 'Expense', amount: 40, date: '2025-08-11'),
    ];
    expect(TransactionTotals.sum(records, type: 'Income'), 100);
    expect(TransactionTotals.sum(records, type: 'Expense'), 40);

    records[0] = transaction(
      id: 1,
      type: 'Expense',
      amount: 75,
      date: '2025-08-10',
    );
    expect(TransactionTotals.sum(records, type: 'Income'), 0);
    expect(TransactionTotals.sum(records, type: 'Expense'), 115);

    records.removeWhere((record) => record['id'] == 2);
    expect(TransactionTotals.sum(records, type: 'Expense'), 75);
  });

  test('empty history and invalid transaction values total zero', () {
    final records = [
      transaction(
        id: 1,
        type: 'Income',
        amount: double.nan,
        date: '2025-08-10',
      ),
      transaction(id: 2, type: 'Expense', amount: 0, date: '2025-08-10'),
      transaction(id: 3, type: 'Other', amount: 500, date: '2025-08-10'),
    ];

    expect(TransactionTotals.sum(const []), 0);
    expect(TransactionTotals.sum(records), 0);
    expect(TransactionTotals.sum(records, type: 'Income'), 0);
    expect(TransactionTotals.sum(records, type: 'Expense'), 0);
  });
}
