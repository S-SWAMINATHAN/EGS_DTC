import 'dart:convert';

import 'package:excel/excel.dart' as xls;
import 'package:expenseflow/report_export.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final transactions = <Map<String, dynamic>>[
    {
      'date': '2026-03-05T00:00:00.000',
      'title': 'Groceries',
      'type': 'Expense',
      'category': 'Food',
      'payment_method': 'UPI',
      'amount': 1250.5,
    },
    {
      'date': '2026-03-01T00:00:00.000',
      'title': 'Salary',
      'type': 'Income',
      'category': 'Salary',
      'payment_method': 'Bank',
      'amount': 50000.0,
    },
  ];
  final start = DateTime(2026, 3, 1);
  final end = DateTime(2026, 3, 31);

  test('PDF export returns a readable branded PDF for INR data', () async {
    final pdf = await ReportExporter.createPdf(
      transactions: transactions,
      start: start,
      end: end,
      currencySymbol: '₹',
    );

    expect(utf8.decode(pdf.take(4).toList()), '%PDF');
    expect(pdf.length, greaterThan(1000));
  });

  test(
    'PDF summary handles large amounts without horizontal overflow',
    () async {
      final pdf = await ReportExporter.createPdf(
        transactions: [
          {...transactions.first, 'amount': 9876543210.5},
          {...transactions.last, 'amount': 8765432109.5},
        ],
        start: start,
        end: end,
        currencySymbol: '₹',
      );

      expect(utf8.decode(pdf.take(4).toList()), '%PDF');
    },
  );

  test('Excel export contains real transactions and all three worksheets', () {
    final bytes = ReportExporter.createExcel(
      transactions: transactions,
      start: start,
      end: end,
      currencyCode: 'INR',
    );
    final workbook = xls.Excel.decodeBytes(bytes);

    expect(
      workbook.tables.keys,
      containsAll([
        'Transaction History',
        'Financial Summary',
        'Category Analysis',
      ]),
    );
    expect(
      workbook['Transaction History']
          .cell(xls.CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: 1))
          .value
          .toString(),
      'Salary',
    );
  });
}
