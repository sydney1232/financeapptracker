import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/utils/date_range_utils.dart';
import '../../analytics/domain/analytics_summary.dart';
import '../../transactions/domain/models/transaction_model.dart';
import '../domain/export_options.dart';
import '../domain/export_result.dart';
import 'csv_export_service.dart';
import 'pdf_export_service.dart';

/// Orchestrates generating PDF/CSV files, saving to local storage,
/// and sharing via the platform's native share sheet.
class ExportCoordinator {
  ExportCoordinator({
    CsvExportService? csvService,
    PdfExportService? pdfService,
    Future<Directory> Function()? directoryProvider,
  }) : _csvService = csvService ?? const CsvExportService(),
       _pdfService = pdfService ?? const PdfExportService(),
       _directoryProvider = directoryProvider ?? _defaultExportsDirectory;

  final CsvExportService _csvService;
  final PdfExportService _pdfService;
  final Future<Directory> Function() _directoryProvider;

  static Future<Directory> _defaultExportsDirectory() async {
    final docs = await getApplicationDocumentsDirectory();
    return Directory(p.join(docs.path, 'exports'));
  }

  /// Generates and persists an export file matching [options].
  Future<ExportResult> generateExport({
    required List<TransactionModel> transactions,
    required ExportOptions options,
  }) async {
    final now = DateTime.now();
    final stamp = DateRangeUtils.fileTimestamp.format(now);
    final fileName = 'ledgerflow_report_$stamp.${options.format.extension}';
    final dir = await _directoryProvider();

    final filtered = transactions.where((tx) {
      if (!options.window.contains(tx.occurredAt)) return false;
      if (options.typeFilter != null && tx.type != options.typeFilter) {
        return false;
      }
      return true;
    }).toList();

    final File file;
    switch (options.format) {
      case ExportFormat.csv:
        file = await _csvService.writeCsvFile(
          transactions: filtered,
          directory: dir,
          fileName: fileName,
        );
      case ExportFormat.pdf:
        final summary = AnalyticsSummary.compute(
          allTransactions: filtered,
          window: options.window,
        );
        file = await _pdfService.writePdfFile(
          transactions: filtered,
          window: options.window,
          summary: summary,
          directory: dir,
          fileName: fileName,
        );
    }

    final byteSize = await file.length();
    return ExportResult(
      filePath: file.path,
      fileName: fileName,
      format: options.format,
      byteSize: byteSize,
      recordCount: filtered.length,
      exportedAt: now,
    );
  }

  /// Opens the native share dialog for a previously exported file.
  Future<ShareResult> shareExport(ExportResult result) {
    return SharePlus.instance.share(
      ShareParams(
        files: [XFile(result.filePath, mimeType: result.format.mimeType)],
        subject: 'LedgerFlow ${result.format.label}',
        text:
            'Financial report (${result.recordCount} transactions) exported from LedgerFlow.',
      ),
    );
  }
}
