import 'package:flutter/foundation.dart';

import 'category_model.dart';

/// Whether a financial entry decreases (expense) or increases (income) balance.
enum TransactionType {
  expense('Expense'),
  income('Income');

  const TransactionType(this.label);
  final String label;

  static TransactionType fromStorage(String value) {
    return TransactionType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => TransactionType.expense,
    );
  }
}

/// Payment channel used for a transaction.
enum PaymentMethod {
  card('Card'),
  cash('Cash'),
  bankTransfer('Bank Transfer'),
  digitalWallet('Digital Wallet');

  const PaymentMethod(this.label);
  final String label;

  static PaymentMethod fromStorage(String value) {
    return PaymentMethod.values.firstWhere(
      (e) => e.name == value,
      orElse: () => PaymentMethod.card,
    );
  }
}

/// Immutable transaction entity hydrated with its linked [CategoryModel].
@immutable
class TransactionModel {
  const TransactionModel({
    required this.id,
    required this.title,
    required this.amountCents,
    required this.type,
    required this.category,
    required this.occurredAt,
    required this.paymentMethod,
    this.notes,
    required this.createdAt,
  });

  final int id;
  final String title;

  /// Always non-negative integer cents. Sign is derived from [type].
  final int amountCents;
  final TransactionType type;
  final CategoryModel category;
  final DateTime occurredAt;
  final PaymentMethod paymentMethod;
  final String? notes;
  final DateTime createdAt;

  bool get isExpense => type == TransactionType.expense;
  bool get isIncome => type == TransactionType.income;

  /// Signed contribution to net balance in cents.
  int get signedAmountCents => isIncome ? amountCents : -amountCents;

  TransactionModel copyWith({
    int? id,
    String? title,
    int? amountCents,
    TransactionType? type,
    CategoryModel? category,
    DateTime? occurredAt,
    PaymentMethod? paymentMethod,
    String? notes,
    bool clearNotes = false,
    DateTime? createdAt,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      title: title ?? this.title,
      amountCents: amountCents ?? this.amountCents,
      type: type ?? this.type,
      category: category ?? this.category,
      occurredAt: occurredAt ?? this.occurredAt,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      notes: clearNotes ? null : (notes ?? this.notes),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TransactionModel &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          title == other.title &&
          amountCents == other.amountCents &&
          type == other.type &&
          category == other.category &&
          occurredAt == other.occurredAt &&
          paymentMethod == other.paymentMethod &&
          notes == other.notes &&
          createdAt == other.createdAt;

  @override
  int get hashCode => Object.hash(
    id,
    title,
    amountCents,
    type,
    category,
    occurredAt,
    paymentMethod,
    notes,
    createdAt,
  );
}

/// Input DTO for creating or updating a transaction.
@immutable
class TransactionDraft {
  const TransactionDraft({
    this.id,
    required this.title,
    required this.amountCents,
    required this.type,
    required this.categoryId,
    required this.occurredAt,
    required this.paymentMethod,
    this.notes,
  });

  final int? id;
  final String title;
  final int amountCents;
  final TransactionType type;
  final int categoryId;
  final DateTime occurredAt;
  final PaymentMethod paymentMethod;
  final String? notes;
}
