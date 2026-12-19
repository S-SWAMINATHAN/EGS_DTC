import 'dart:typed_data';

import 'package:excel/excel.dart' as xls;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

class ReportExporter {
  static const _excelMime =
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

  static String fileName(DateTime start, DateTime end, String extension) {
    final first = DateFormat('yyyyMMdd').format(start);
    final last = DateFormat('yyyyMMdd').format(end);
    return 'expenseflow_report_$first-$last.$extension';
  }

  static List<Map<String, dynamic>> _ordered(
    List<Map<String, dynamic>> transactions,
  ) {
    final result = List<Map<String, dynamic>>.from(transactions);
    result.sort((a, b) => '${a['date']}'.compareTo('${b['date']}'));
    return result;
  }

  static double _sum(
    Iterable<Map<String, dynamic>> transactions, {
    required bool income,
  }) => transactions
      .where((entry) => (entry['type'] == 'Income') == income)
      .fold<double>(
        0,
        (total, entry) => total + (entry['amount'] as num).toDouble(),
      );

  static Map<String, double> _categories(
    Iterable<Map<String, dynamic>> transactions,
  ) {
    final totals = <String, double>{};
    for (final entry in transactions.where((e) => e['type'] != 'Income')) {
      final name = '${entry['category']}';
      totals[name] = (totals[name] ?? 0) + (entry['amount'] as num).toDouble();
    }
    return totals;
  }

  static Map<String, ({double income, double expense})> _monthly(
    Iterable<Map<String, dynamic>> transactions,
  ) {
    final totals = <String, ({double income, double expense})>{};
    for (final entry in transactions) {
      final date = DateTime.tryParse('${entry['date']}');
      if (date == null) continue;
      final key = DateFormat('yyyy-MM').format(date);
      final current = totals[key] ?? (income: 0.0, expense: 0.0);
      final amount = (entry['amount'] as num).toDouble();
      totals[key] = entry['type'] == 'Income'
          ? (income: current.income + amount, expense: current.expense)
          : (income: current.income, expense: current.expense + amount);
    }
    return totals;
  }

  static Future<Uint8List> createPdf({
    required List<Map<String, dynamic>> transactions,
    required DateTime start,
    required DateTime end,
    required String currencySymbol,
  }) async {
    final entries = _ordered(transactions);
    final income = _sum(entries, income: true);
    final expenses = _sum(entries, income: false);
    final categories = _categories(entries).entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final months = _monthly(entries).entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    final pdfSymbol = currencySymbol == '₹' ? 'INR ' : currencySymbol;
    final formatMoney = NumberFormat.currency(
      locale: 'en_IN',
      symbol: pdfSymbol,
      decimalDigits: 2,
    );
    final dateFormat = DateFormat('dd MMM yyyy');
    final document = pw.Document();
    final heading = pw.TextStyle(
      fontSize: 20,
      fontWeight: pw.FontWeight.bold,
      color: PdfColor.fromHex('#102C35'),
    );
    final accent = PdfColor.fromHex('#168F78');

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('ExpenseFlow', style: heading),
                  pw.SizedBox(height: 3),
                  pw.Text(
                    'Your money, in control',
                    style: const pw.TextStyle(color: PdfColors.grey700),
                  ),
                ],
              ),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#E7F5F0'),
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Text(
                  'FINANCIAL REPORT',
                  style: pw.TextStyle(
                    color: accent,
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 18),
          pw.Text('Financial report', style: heading),
          pw.Text(
            '${dateFormat.format(start)} - ${dateFormat.format(end)}',
            style: const pw.TextStyle(color: PdfColors.grey700, fontSize: 10),
          ),
          pw.SizedBox(height: 16),
          pw.Row(
            children: [
              _pdfSummary('Total income', formatMoney.format(income), accent),
              pw.SizedBox(width: 8),
              _pdfSummary(
                'Total expenses',
                formatMoney.format(expenses),
                PdfColors.red700,
              ),
              pw.SizedBox(width: 8),
              _pdfSummary(
                'Balance / savings',
                formatMoney.format(income - expenses),
                income >= expenses ? accent : PdfColors.red700,
              ),
            ],
          ),
          pw.SizedBox(height: 18),
          pw.Text('Category-wise expenses', style: _pdfSectionStyle),
          pw.SizedBox(height: 6),
          if (categories.isEmpty)
            pw.Text('No expenses in the selected date range.')
          else
            pw.TableHelper.fromTextArray(
              headers: const ['Category', 'Total expenses'],
              data: categories
                  .map((item) => [item.key, formatMoney.format(item.value)])
                  .toList(),
              headerStyle: pw.TextStyle(
                color: PdfColors.white,
                fontWeight: pw.FontWeight.bold,
              ),
              headerDecoration: pw.BoxDecoration(color: accent),
              cellStyle: const pw.TextStyle(fontSize: 9),
              cellPadding: const pw.EdgeInsets.all(6),
              border: pw.TableBorder.all(
                color: PdfColor.fromHex('#D8E2DF'),
                width: .5,
              ),
            ),
          pw.SizedBox(height: 16),
          pw.Text('Monthly financial summary', style: _pdfSectionStyle),
          pw.SizedBox(height: 6),
          if (months.isEmpty)
            pw.Text('No monthly activity in the selected date range.')
          else
            pw.TableHelper.fromTextArray(
              headers: const ['Month', 'Income', 'Expenses', 'Net savings'],
              data: months
                  .map(
                    (item) => [
                      DateFormat('MMMM yyyy')
                          .format(DateTime.parse('${item.key}-01')),
                      formatMoney.format(item.value.income),
                      formatMoney.format(item.value.expense),
                      formatMoney.format(
                        item.value.income - item.value.expense,
                      ),
                    ],
                  )
                  .toList(),
              headerStyle: pw.TextStyle(
                color: PdfColors.white,
                fontWeight: pw.FontWeight.bold,
              ),
              headerDecoration: pw.BoxDecoration(color: accent),
              cellStyle: const pw.TextStyle(fontSize: 8),
              cellPadding: const pw.EdgeInsets.all(5),
              border: pw.TableBorder.all(
                color: PdfColor.fromHex('#D8E2DF'),
                width: .5,
              ),
            ),
          pw.SizedBox(height: 16),
          pw.Text('Transaction history', style: _pdfSectionStyle),
          pw.SizedBox(height: 6),
          if (entries.isEmpty)
            pw.Text('No transactions in the selected date range.')
          else
            pw.TableHelper.fromTextArray(
              headers: const [
                'Date',
                'Description',
                'Type',
                'Category',
                'Amount',
              ],
              data: entries.map((entry) {
                final date = DateTime.tryParse('${entry['date']}');
                return [
                  date == null ? '-' : dateFormat.format(date),
                  '${entry['title']}',
                  '${entry['type'] ?? 'Expense'}',
                  '${entry['category']}',
                  formatMoney.format((entry['amount'] as num).toDouble()),
                ];
              }).toList(),
              headerStyle: pw.TextStyle(
                color: PdfColors.white,
                fontWeight: pw.FontWeight.bold,
              ),
              headerDecoration: pw.BoxDecoration(color: accent),
              cellStyle: const pw.TextStyle(fontSize: 8),
              cellPadding: const pw.EdgeInsets.all(5),
              border: pw.TableBorder.all(
                color: PdfColor.fromHex('#D8E2DF'),
                width: .5,
              ),
              columnWidths: {
                0: const pw.FixedColumnWidth(55),
                1: const pw.FlexColumnWidth(2),
                2: const pw.FixedColumnWidth(48),
                3: const pw.FlexColumnWidth(1),
                4: const pw.FixedColumnWidth(70),
              },
            ),
          pw.SizedBox(height: 8),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Text(
              'Income ${formatMoney.format(income)}   |   '
              'Expenses ${formatMoney.format(expenses)}   |   '
              'Net ${formatMoney.format(income - expenses)}',
              style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
            ),
          ),
        ],
      ),
    );
    return document.save();
  }

  static final _pdfSectionStyle = pw.TextStyle(
    fontSize: 13,
    fontWeight: pw.FontWeight.bold,
    color: PdfColors.black,
  );

  static pw.Widget _pdfSummary(String title, String value, PdfColor color) =>
      pw.Expanded(
        child: pw.Container(
          padding: const pw.EdgeInsets.all(9),
          decoration: pw.BoxDecoration(
            color: PdfColor.fromHex('#F5F8F7'),
            borderRadius: pw.BorderRadius.circular(7),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                title,
                style: const pw.TextStyle(
                  fontSize: 8,
                  color: PdfColors.grey700,
                ),
              ),
              pw.SizedBox(height: 4),
              pw.FittedBox(
                fit: pw.BoxFit.scaleDown,
                alignment: pw.Alignment.centerLeft,
                child: pw.Text(
                  value,
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      );

  static Uint8List createExcel({
    required List<Map<String, dynamic>> transactions,
    required DateTime start,
    required DateTime end,
    required String currencyCode,
  }) {
    final entries = _ordered(transactions);
    final income = _sum(entries, income: true);
    final expenses = _sum(entries, income: false);
    final excel = xls.Excel.createExcel();
    excel.rename('Sheet1', 'Transaction History');
    final transactionSheet = excel['Transaction History'];
    final summarySheet = excel['Financial Summary'];
    final categorySheet = excel['Category Analysis'];
    final headerStyle = xls.CellStyle(
      bold: true,
      fontColorHex: xls.ExcelColor.white,
      backgroundColorHex: xls.ExcelColor.fromHexString('FF168F78'),
    );

    void addRow(xls.Sheet sheet, List<xls.CellValue?> row) {
      sheet.appendRow(row);
    }

    void styleHeader(xls.Sheet sheet, int columns) {
      for (var column = 0; column < columns; column++) {
        sheet
                .cell(
                  xls.CellIndex.indexByColumnRow(
                    columnIndex: column,
                    rowIndex: 0,
                  ),
                )
                .cellStyle =
            headerStyle;
      }
    }

    addRow(transactionSheet, [
      for (final title in const [
        'Date',
        'Description',
        'Type',
        'Category',
        'Payment method',
        'Amount',
        'Currency',
      ])
        xls.TextCellValue(title),
    ]);
    final dateFormat = DateFormat('yyyy-MM-dd');
    for (final entry in entries) {
      final date = DateTime.tryParse('${entry['date']}');
      addRow(transactionSheet, [
        xls.TextCellValue(date == null ? '' : dateFormat.format(date)),
        xls.TextCellValue('${entry['title']}'),
        xls.TextCellValue('${entry['type'] ?? 'Expense'}'),
        xls.TextCellValue('${entry['category']}'),
        xls.TextCellValue('${entry['payment_method'] ?? 'Cash'}'),
        xls.DoubleCellValue((entry['amount'] as num).toDouble()),
        xls.TextCellValue(currencyCode),
      ]);
    }
    styleHeader(transactionSheet, 7);
    for (final (index, width) in [
      14.0,
      30.0,
      14.0,
      20.0,
      18.0,
      16.0,
      12.0,
    ].indexed) {
      transactionSheet.setColumnWidth(index, width);
    }

    addRow(summarySheet, [
      xls.TextCellValue('ExpenseFlow financial summary'),
      xls.TextCellValue('Value'),
    ]);
    addRow(summarySheet, [
      xls.TextCellValue('Date range'),
      xls.TextCellValue(
        '${dateFormat.format(start)} to ${dateFormat.format(end)}',
      ),
    ]);
    addRow(summarySheet, [
      xls.TextCellValue('Total income'),
      xls.DoubleCellValue(income),
    ]);
    addRow(summarySheet, [
      xls.TextCellValue('Total expenses'),
      xls.DoubleCellValue(expenses),
    ]);
    addRow(summarySheet, [
      xls.TextCellValue('Remaining balance / savings'),
      xls.DoubleCellValue(income - expenses),
    ]);
    addRow(summarySheet, [
      xls.TextCellValue('Currency'),
      xls.TextCellValue(currencyCode),
    ]);
    addRow(summarySheet, []);
    addRow(summarySheet, [
      xls.TextCellValue('Monthly summary'),
      xls.TextCellValue('Income'),
      xls.TextCellValue('Expenses'),
      xls.TextCellValue('Net savings'),
    ]);
    final months = _monthly(entries).entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    for (final item in months) {
      addRow(summarySheet, [
        xls.TextCellValue(item.key),
        xls.DoubleCellValue(item.value.income),
        xls.DoubleCellValue(item.value.expense),
        xls.DoubleCellValue(item.value.income - item.value.expense),
      ]);
    }
    styleHeader(summarySheet, 2);
    summarySheet
            .cell(xls.CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 7))
            .cellStyle =
        headerStyle;
    for (var column = 1; column < 4; column++) {
      summarySheet
              .cell(
                xls.CellIndex.indexByColumnRow(
                  columnIndex: column,
                  rowIndex: 7,
                ),
              )
              .cellStyle =
          headerStyle;
    }
    summarySheet.setColumnWidth(0, 34);
    for (var column = 1; column < 4; column++) {
      summarySheet.setColumnWidth(column, 21);
    }

    addRow(categorySheet, [
      xls.TextCellValue('Category'),
      xls.TextCellValue('Expense total'),
      xls.TextCellValue('Share of expenses'),
      xls.TextCellValue('Currency'),
    ]);
    final categoryTotals = _categories(entries).entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    for (final category in categoryTotals) {
      addRow(categorySheet, [
        xls.TextCellValue(category.key),
        xls.DoubleCellValue(category.value),
        xls.TextCellValue(
          expenses == 0
              ? '0%'
              : '${(category.value / expenses * 100).toStringAsFixed(1)}%',
        ),
        xls.TextCellValue(currencyCode),
      ]);
    }
    styleHeader(categorySheet, 4);
    categorySheet.setColumnWidth(0, 25);
    categorySheet.setColumnWidth(1, 20);
    categorySheet.setColumnWidth(2, 22);
    categorySheet.setColumnWidth(3, 12);

    final bytes = excel.encode();
    if (bytes == null) throw StateError('Could not generate Excel workbook');
    return Uint8List.fromList(bytes);
  }

  static Future<void> shareExcel(Uint8List bytes, String filename) async {
    await SharePlus.instance.share(
      ShareParams(
        title: 'ExpenseFlow financial report',
        files: [XFile.fromData(bytes, mimeType: _excelMime, name: filename)],
        fileNameOverrides: [filename],
      ),
    );
  }

  static Future<void> shareReports({
    required Uint8List pdf,
    required Uint8List excel,
    required String pdfName,
    required String excelName,
  }) async {
    await SharePlus.instance.share(
      ShareParams(
        title: 'ExpenseFlow financial report',
        files: [
          XFile.fromData(pdf, mimeType: 'application/pdf', name: pdfName),
          XFile.fromData(excel, mimeType: _excelMime, name: excelName),
        ],
        fileNameOverrides: [pdfName, excelName],
      ),
    );
  }
}
