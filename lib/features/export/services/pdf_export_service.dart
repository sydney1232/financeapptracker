import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_range_utils.dart';
import '../../analytics/domain/analytics_summary.dart';
import '../../transactions/domain/models/transaction_model.dart';

/// Generates structured multi-page PDF financial reports containing KPI
/// summaries, category breakdowns, and an itemized transaction ledger.
class PdfExportService {
  const PdfExportService();

  static const _brandPrimary = PdfColor.fromInt(0xFF0F766E);
  static const _surfaceTint = PdfColor.fromInt(0xFFF1F5F5);
  static const _borderColor = PdfColor.fromInt(0xFFD6DFDF);
  static const _mutedText = PdfColor.fromInt(0xFF526060);
  static const _incomeColor = PdfColor.fromInt(0xFF15803D);
  static const _expenseColor = PdfColor.fromInt(0xFFDC2626);

  /// Generates PDF bytes for [transactions] within [window].
  Future<Uint8List> buildPdfBytes({
    required List<TransactionModel> transactions,
    required DateRangeWindow window,
    required AnalyticsSummary summary,
    DateTime? generatedAt,
  }) async {
    final doc = pw.Document(
      title: 'LedgerFlow Financial Report (${window.label})',
      author: 'LedgerFlow Finance Tracker',
    );
    final timestamp = generatedAt ?? DateTime.now();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (context) => _buildHeader(window.label, timestamp),
        footer: (context) => _buildFooter(context),
        build: (context) => [
          pw.SizedBox(height: 16),
          _buildKpiRow(summary, transactions.length),
          pw.SizedBox(height: 20),
          if (summary.categoryBreakdowns.isNotEmpty) ...[
            pw.Text(
              'Spending by Category',
              style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
                color: _brandPrimary,
              ),
            ),
            pw.SizedBox(height: 8),
            _buildCategoryTable(summary.categoryBreakdowns),
            pw.SizedBox(height: 20),
          ],
          pw.Text(
            'Itemized Transactions (${transactions.length})',
            style: pw.TextStyle(
              fontSize: 13,
              fontWeight: pw.FontWeight.bold,
              color: _brandPrimary,
            ),
          ),
          pw.SizedBox(height: 8),
          if (transactions.isEmpty)
            pw.Container(
              padding: const pw.EdgeInsets.all(14),
              decoration: pw.BoxDecoration(
                color: _surfaceTint,
                borderRadius: pw.BorderRadius.circular(6),
              ),
              child: pw.Text(
                'No transactions recorded for this period.',
                style: const pw.TextStyle(color: _mutedText, fontSize: 10),
              ),
            )
          else
            _buildTransactionsTable(transactions),
        ],
      ),
    );

    return doc.save();
  }

  /// Writes a PDF financial report to [directory] with [fileName].
  Future<File> writePdfFile({
    required List<TransactionModel> transactions,
    required DateRangeWindow window,
    required AnalyticsSummary summary,
    required Directory directory,
    required String fileName,
  }) async {
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    final bytes = await buildPdfBytes(
      transactions: transactions,
      window: window,
      summary: summary,
    );
    final file = File(p.join(directory.path, fileName));
    return file.writeAsBytes(bytes, flush: true);
  }

  pw.Widget _buildHeader(String periodLabel, DateTime generatedAt) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 12),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: _brandPrimary, width: 2),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'LedgerFlow Financial Statement',
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                  color: _brandPrimary,
                ),
              ),
              pw.SizedBox(height: 3),
              pw.Text(
                'Period: $periodLabel',
                style: const pw.TextStyle(fontSize: 10, color: _mutedText),
              ),
            ],
          ),
          pw.Text(
            'Generated ${DateRangeUtils.shortDate.format(generatedAt)}',
            style: const pw.TextStyle(fontSize: 9, color: _mutedText),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildFooter(pw.Context context) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(top: 8),
      decoration: const pw.BoxDecoration(
        border: pw.Border(top: pw.BorderSide(color: _borderColor, width: 0.7)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'LedgerFlow | Personal Finance Tracker',
            style: const pw.TextStyle(fontSize: 8.5, color: _mutedText),
          ),
          pw.Text(
            'Page ${context.pageNumber} of ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 8.5, color: _mutedText),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildKpiRow(AnalyticsSummary summary, int count) {
    return pw.Row(
      children: [
        pw.Expanded(
          child: _kpiTile(
            'Total Income',
            CurrencyFormatter.formatCents(summary.totalIncomeCents),
            _incomeColor,
          ),
        ),
        pw.SizedBox(width: 8),
        pw.Expanded(
          child: _kpiTile(
            'Total Expenses',
            CurrencyFormatter.formatCents(summary.totalExpenseCents),
            _expenseColor,
          ),
        ),
        pw.SizedBox(width: 8),
        pw.Expanded(
          child: _kpiTile(
            'Net Balance',
            CurrencyFormatter.formatCents(
              summary.netBalanceCents,
              showSign: true,
            ),
            summary.netBalanceCents >= 0 ? _incomeColor : _expenseColor,
          ),
        ),
        pw.SizedBox(width: 8),
        pw.Expanded(
          child: _kpiTile('Entries', '$count', _brandPrimary),
        ),
      ],
    );
  }

  pw.Widget _kpiTile(String label, String value, PdfColor accent) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: _surfaceTint,
        borderRadius: pw.BorderRadius.circular(6),
        border: pw.Border.all(color: _borderColor, width: 0.7),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            label,
            style: const pw.TextStyle(fontSize: 8.5, color: _mutedText),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 12.5,
              fontWeight: pw.FontWeight.bold,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildCategoryTable(List<CategoryBreakdown> breakdowns) {
    return pw.TableHelper.fromTextArray(
      headerStyle: pw.TextStyle(
        fontSize: 9.5,
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.white,
      ),
      headerDecoration: const pw.BoxDecoration(color: _brandPrimary),
      cellStyle: const pw.TextStyle(fontSize: 9),
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      border: pw.TableBorder.all(color: _borderColor, width: 0.5),
      columnWidths: {
        0: const pw.FlexColumnWidth(3),
        1: const pw.FlexColumnWidth(1.2),
        2: const pw.FlexColumnWidth(1.8),
        3: const pw.FlexColumnWidth(1.2),
      },
      cellAlignments: {
        0: pw.Alignment.centerLeft,
        1: pw.Alignment.centerRight,
        2: pw.Alignment.centerRight,
        3: pw.Alignment.centerRight,
      },
      headers: const ['Category', 'Count', 'Total Spent', 'Share'],
      data: breakdowns
          .map(
            (b) => [
              b.category.name,
              '${b.transactionCount}',
              CurrencyFormatter.formatCents(b.totalCents),
              '${b.percentage.toStringAsFixed(1)}%',
            ],
          )
          .toList(),
    );
  }

  pw.Widget _buildTransactionsTable(List<TransactionModel> transactions) {
    return pw.TableHelper.fromTextArray(
      headerStyle: pw.TextStyle(
        fontSize: 9,
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.white,
      ),
      headerDecoration: const pw.BoxDecoration(color: _brandPrimary),
      oddRowDecoration: const pw.BoxDecoration(color: _surfaceTint),
      cellStyle: const pw.TextStyle(fontSize: 8.5),
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      border: pw.TableBorder.all(color: _borderColor, width: 0.5),
      columnWidths: {
        0: const pw.FlexColumnWidth(1.5),
        1: const pw.FlexColumnWidth(2.8),
        2: const pw.FlexColumnWidth(2.0),
        3: const pw.FlexColumnWidth(1.5),
        4: const pw.FlexColumnWidth(1.1),
        5: const pw.FlexColumnWidth(1.5),
      },
      cellAlignments: {
        0: pw.Alignment.centerLeft,
        1: pw.Alignment.centerLeft,
        2: pw.Alignment.centerLeft,
        3: pw.Alignment.centerLeft,
        4: pw.Alignment.center,
        5: pw.Alignment.centerRight,
      },
      headers: const [
        'Date',
        'Description',
        'Category',
        'Method',
        'Type',
        'Amount',
      ],
      data: transactions
          .map(
            (tx) => [
              DateRangeUtils.isoDate.format(tx.occurredAt),
              tx.title,
              tx.category.name,
              tx.paymentMethod.label,
              tx.type.label,
              CurrencyFormatter.formatCents(
                tx.signedAmountCents,
                showSign: true,
              ),
            ],
          )
          .toList(),
    );
  }
}
