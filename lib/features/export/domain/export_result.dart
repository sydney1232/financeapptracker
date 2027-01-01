import 'package:flutter/foundation.dart';

import 'export_options.dart';

@immutable
class ExportResult {
  const ExportResult({
    required this.filePath,
    required this.fileName,
    required this.format,
    required this.byteSize,
    required this.recordCount,
    required this.exportedAt,
  });

  final String filePath;
  final String fileName;
  final ExportFormat format;
  final int byteSize;
  final int recordCount;
  final DateTime exportedAt;

  String get readableSize {
    if (byteSize < 1024) return '$byteSize B';
    final kb = byteSize / 1024.0;
    if (kb < 1024) return '${kb.toStringAsFixed(1)} KB';
    return '${(kb / 1024.0).toStringAsFixed(2)} MB';
  }
}
