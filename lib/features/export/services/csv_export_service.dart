import 'dart:convert';
import 'dart:io';

import 'package:csv/csv.dart';
import 'package:path/path.dart' as p;

import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_range_utils.dart';
import '../../transactions/domain/models/transaction_model.dart';

/// Builds RFC-4180 compliant CSV spreadsheets from finance transactions.
class CsvExportService {
  const CsvExportService();

  static const List<String> headers = [
    'Date',
    'Title',
    'Category',
    'Type',
    'Payment Method',
    'Amount (USD)',
    'Signed Amount (USD)',
    'Notes',
  ];

  /// Converts [transactions] into a UTF-8 CSV string.
  String buildCsvContent(List<TransactionModel> transactions) {
    final rows = <List<dynamic>>[
      headers,
      for (final tx in transactions)
        [
          DateRangeUtils.isoDate.format(tx.occurredAt),
          tx.title,
          tx.category.name,
          tx.type.label,
          tx.paymentMethod.label,
          CurrencyFormatter.toPlainDecimal(tx.amountCents),
          CurrencyFormatter.toPlainDecimal(tx.signedAmountCents),
          tx.notes ?? '',
        ],
    ];

    return csv.encoder.convert(rows);
  }

  /// Writes [transactions] as a CSV file inside [directory].
  Future<File> writeCsvFile({
    required List<TransactionModel> transactions,
    required Directory directory,
    required String fileName,
  }) async {
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    final content = buildCsvContent(transactions);
    final file = File(p.join(directory.path, fileName));
    return file.writeAsString(content, encoding: utf8, flush: true);
  }
}
