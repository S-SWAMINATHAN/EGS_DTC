import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';

import '../models/entry.dart';
import '../providers/auth_provider.dart';
import '../providers/entry_provider.dart';

final _money = NumberFormat.currency(
  locale: 'en_IN',
  symbol: 'Rs. ',
  decimalDigits: 2,
);

/// Builds a PDF report for [month] and opens the download / share dialog.
Future<void> downloadMonthlyReport(BuildContext context, DateTime month) async {
  final p = context.read<EntryProvider>();
  final user = context.read<AuthProvider>().currentUser ?? '';
  final messenger = ScaffoldMessenger.of(context);
  final label = DateFormat('MMMM yyyy').format(month);

  final entries =
      p.entries
          .where(
            (e) => e.date.year == month.year && e.date.month == month.month,
          )
          .toList()
        ..sort((a, b) => a.date.compareTo(b.date));

  if (entries.isEmpty) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('No expenses in $label')));
    return;
  }

  try {
    final bytes = await _buildPdf(user, month, entries, p.budget);
    await Printing.sharePdf(
      bytes: bytes,
      filename: 'SpendWise_${DateFormat('yyyy_MM').format(month)}.pdf',
    );
  } catch (e) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Could not create the report')),
      );
  }
}

Future<Uint8List> _buildPdf(
  String user,
  DateTime month,
  List<Entry> entries,
  double budget,
) async {
  const navy = PdfColor.fromInt(0xFF14532D);
  const lightRow = PdfColor.fromInt(0xFFFAF9F6);
  const grey = PdfColor.fromInt(0xFF64748B);

  double sum(Iterable<Entry> l) => l.fold(0.0, (a, e) => a + e.amount);
  final total = sum(entries);
  final home = sum(entries.where((e) => e.type == 'Home'));
  final work = sum(entries.where((e) => e.type == 'Work'));
  final highest = entries.reduce((a, b) => a.amount >= b.amount ? a : b);

  final cat = <String, double>{};
  final catCount = <String, int>{};
  for (final e in entries) {
    cat[e.category] = (cat[e.category] ?? 0) + e.amount;
    catCount[e.category] = (catCount[e.category] ?? 0) + 1;
  }
  final catKeys = cat.keys.toList()..sort((a, b) => cat[b]!.compareTo(cat[a]!));

  pw.Widget box(String label, String value) => pw.Expanded(
    child: pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: lightRow,
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(label, style: const pw.TextStyle(fontSize: 9, color: grey)),
          pw.SizedBox(height: 3),
          pw.Text(
            value,
            style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
          ),
        ],
      ),
    ),
  );

  final doc = pw.Document();
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      footer: (ctx) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text(
          'Page ${ctx.pageNumber} of ${ctx.pagesCount}',
          style: const pw.TextStyle(fontSize: 9, color: grey),
        ),
      ),
      build: (ctx) => [
        pw.Container(
          padding: const pw.EdgeInsets.all(16),
          decoration: pw.BoxDecoration(
            color: navy,
            borderRadius: pw.BorderRadius.circular(10),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'SpendWise Monthly Report',
                style: pw.TextStyle(
                  fontSize: 20,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white,
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                '${DateFormat('MMMM yyyy').format(month)}   |   User: $user',
                style: const pw.TextStyle(fontSize: 11, color: PdfColors.white),
              ),
            ],
          ),
        ),
        pw.SizedBox(height: 14),
        pw.Row(
          children: [
            box('Total spent', _money.format(total)),
            pw.SizedBox(width: 8),
            box('Home', _money.format(home)),
            pw.SizedBox(width: 8),
            box('Work', _money.format(work)),
          ],
        ),
        pw.SizedBox(height: 8),
        pw.Row(
          children: [
            box('Entries', '${entries.length}'),
            pw.SizedBox(width: 8),
            box(
              'Highest expense',
              '${_money.format(highest.amount)} (${highest.title})',
            ),
            pw.SizedBox(width: 8),
            box(
              'Budget',
              budget > 0
                  ? '${_money.format(budget)} (${(total / budget * 100).toStringAsFixed(0)}% used)'
                  : 'Not set',
            ),
          ],
        ),
        pw.SizedBox(height: 18),
        pw.Text(
          'Spending by category',
          style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 6),
        pw.TableHelper.fromTextArray(
          headers: ['Category', 'Entries', 'Amount', 'Share'],
          data: [
            for (final k in catKeys)
              [
                k,
                '${catCount[k]}',
                _money.format(cat[k]!),
                '${(cat[k]! / total * 100).toStringAsFixed(1)}%',
              ],
          ],
          headerStyle: pw.TextStyle(
            color: PdfColors.white,
            fontWeight: pw.FontWeight.bold,
            fontSize: 10,
          ),
          headerDecoration: const pw.BoxDecoration(color: navy),
          cellStyle: const pw.TextStyle(fontSize: 10),
          oddRowDecoration: const pw.BoxDecoration(color: lightRow),
          cellAlignments: {
            0: pw.Alignment.centerLeft,
            1: pw.Alignment.centerRight,
            2: pw.Alignment.centerRight,
            3: pw.Alignment.centerRight,
          },
        ),
        pw.SizedBox(height: 18),
        pw.Text(
          'All expenses',
          style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 6),
        pw.TableHelper.fromTextArray(
          headers: ['Date', 'Title', 'Category', 'Type', 'Amount'],
          data: [
            for (final e in entries)
              [
                DateFormat('dd MMM').format(e.date),
                e.title,
                e.category,
                e.type,
                _money.format(e.amount),
              ],
          ],
          headerStyle: pw.TextStyle(
            color: PdfColors.white,
            fontWeight: pw.FontWeight.bold,
            fontSize: 10,
          ),
          headerDecoration: const pw.BoxDecoration(color: navy),
          cellStyle: const pw.TextStyle(fontSize: 10),
          oddRowDecoration: const pw.BoxDecoration(color: lightRow),
          columnWidths: {
            0: const pw.FixedColumnWidth(55),
            1: const pw.FlexColumnWidth(3),
            2: const pw.FlexColumnWidth(2),
            3: const pw.FixedColumnWidth(50),
            4: const pw.FixedColumnWidth(85),
          },
          cellAlignments: {
            0: pw.Alignment.centerLeft,
            1: pw.Alignment.centerLeft,
            2: pw.Alignment.centerLeft,
            3: pw.Alignment.centerLeft,
            4: pw.Alignment.centerRight,
          },
        ),
      ],
    ),
  );

  return doc.save();
}
