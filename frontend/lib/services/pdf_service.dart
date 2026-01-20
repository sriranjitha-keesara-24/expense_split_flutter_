import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:intl/intl.dart';

class PdfService {
  static Future<Uint8List> generateExpenseReport({
    required List<Map<String, dynamic>> expenses,
    required Map<String, dynamic> summary,
    required String dateRange,
    required String userName,
  }) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          _buildHeader(dateRange, userName),
          pw.SizedBox(height: 20),
          _buildSummary(summary),
          pw.SizedBox(height: 20),
          _buildExpenseTable(expenses),
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 20),
            child: pw.Text(
              'Generated on ${DateFormat('MMM dd, yyyy HH:mm').format(DateTime.now())}',
              style: pw.TextStyle(color: PdfColors.grey700, fontSize: 10),
            ),
          ),
        ],
      ),
    );

    return pdf.save();
  }

  static pw.Widget _buildHeader(String dateRange, String userName) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Expense Report',
              style: pw.TextStyle(
                fontSize: 24,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.indigo,
              ),
            ),
            pw.Text(
              'ExpenseSplit',
              style: pw.TextStyle(
                fontSize: 18,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.grey700,
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 10),
        pw.Text('User: $userName', style: const pw.TextStyle(fontSize: 12)),
        pw.Text(
          'Report Period: $dateRange',
          style: const pw.TextStyle(fontSize: 12),
        ),
        pw.Divider(thickness: 1, color: PdfColors.grey300),
      ],
    );
  }

  static pw.Widget _buildSummary(Map<String, dynamic> summary) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Summary',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 10),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              _buildSummaryItem(
                'Total Expenses',
                '${summary['totalExpenses']}',
              ),
              _buildSummaryItem(
                'Total Amount',
                '\$${summary['totalAmount'].toStringAsFixed(2)}',
              ),
              _buildSummaryItem(
                'Your Share',
                '\$${summary['totalYourShare'].toStringAsFixed(2)}',
              ),
              _buildSummaryItem(
                'Net Balance',
                '\$${summary['netBalance'].toStringAsFixed(2)}',
              ),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildSummaryItem(String label, String value) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          label,
          style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
        ),
        pw.SizedBox(height: 2),
        pw.Text(
          value,
          style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
        ),
      ],
    );
  }

  static pw.Widget _buildExpenseTable(List<Map<String, dynamic>> expenses) {
    final headers = [
      'Date',
      'Description',
      'Group',
      'Category',
      'Total',
      'Your Share',
    ];

    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: expenses
          .map(
            (e) => [
              e['date'],
              e['description'],
              e['group'],
              e['category'],
              '\$${e['amount'].toStringAsFixed(2)}',
              '\$${e['yourShare'].toStringAsFixed(2)}',
            ],
          )
          .toList(),
      headerStyle: pw.TextStyle(
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.white,
      ),
      headerDecoration: const pw.BoxDecoration(color: PdfColors.indigo),
      cellHeight: 30,
      cellAlignments: {
        0: pw.Alignment.centerLeft,
        1: pw.Alignment.centerLeft,
        2: pw.Alignment.centerLeft,
        3: pw.Alignment.centerLeft,
        4: pw.Alignment.centerRight,
        5: pw.Alignment.centerRight,
      },
    );
  }
}
