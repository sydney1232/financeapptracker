import 'package:flutter/foundation.dart';

import '../../../core/utils/date_range_utils.dart';
import '../../transactions/domain/models/transaction_model.dart';

enum ExportFormat {
  pdf('PDF Report', 'pdf', 'application/pdf'),
  csv('CSV Spreadsheet', 'csv', 'text/csv');

  const ExportFormat(this.label, this.extension, this.mimeType);

  final String label;
  final String extension;
  final String mimeType;
}

@immutable
class ExportOptions {
  const ExportOptions({
    required this.format,
    required this.window,
    this.typeFilter,
  });

  final ExportFormat format;
  final DateRangeWindow window;
  final TransactionType? typeFilter;
}
