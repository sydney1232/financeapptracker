import 'package:flutter/foundation.dart';

import 'transaction_model.dart';

/// Filter criteria for querying or filtering transactions.
@immutable
class TransactionFilter {
  const TransactionFilter({
    this.searchQuery = '',
    this.type,
    this.categoryId,
    this.startDate,
    this.endExclusive,
  });

  final String searchQuery;
  final TransactionType? type;
  final int? categoryId;
  final DateTime? startDate;
  final DateTime? endExclusive;

  bool get hasActiveFilters =>
      searchQuery.trim().isNotEmpty ||
      type != null ||
      categoryId != null ||
      startDate != null ||
      endExclusive != null;

  bool matches(TransactionModel tx) {
    if (type != null && tx.type != type) return false;
    if (categoryId != null && tx.category.id != categoryId) return false;
    if (startDate != null && tx.occurredAt.isBefore(startDate!)) return false;
    if (endExclusive != null && !tx.occurredAt.isBefore(endExclusive!)) {
      return false;
    }

    final query = searchQuery.trim().toLowerCase();
    if (query.isNotEmpty) {
      final inTitle = tx.title.toLowerCase().contains(query);
      final inCategory = tx.category.name.toLowerCase().contains(query);
      final inNotes = (tx.notes ?? '').toLowerCase().contains(query);
      final inMethod = tx.paymentMethod.label.toLowerCase().contains(query);
      if (!inTitle && !inCategory && !inNotes && !inMethod) return false;
    }

    return true;
  }

  TransactionFilter copyWith({
    String? searchQuery,
    TransactionType? type,
    bool clearType = false,
    int? categoryId,
    bool clearCategory = false,
    DateTime? startDate,
    bool clearStartDate = false,
    DateTime? endExclusive,
    bool clearEndExclusive = false,
  }) {
    return TransactionFilter(
      searchQuery: searchQuery ?? this.searchQuery,
      type: clearType ? null : (type ?? this.type),
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      startDate: clearStartDate ? null : (startDate ?? this.startDate),
      endExclusive: clearEndExclusive
          ? null
          : (endExclusive ?? this.endExclusive),
    );
  }
}
