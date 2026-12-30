import 'package:flutter/foundation.dart';

/// Domain entity representing an expense or income category.
@immutable
class CategoryModel {
  const CategoryModel({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.colorHex,
    required this.isIncome,
    this.monthlyBudgetCents,
  });

  final int id;
  final String name;
  final String iconKey;
  final int colorHex;
  final bool isIncome;

  /// Optional monthly spending limit in integer cents (for expense categories).
  final int? monthlyBudgetCents;

  CategoryModel copyWith({
    int? id,
    String? name,
    String? iconKey,
    int? colorHex,
    bool? isIncome,
    int? monthlyBudgetCents,
    bool clearBudget = false,
  }) {
    return CategoryModel(
      id: id ?? this.id,
      name: name ?? this.name,
      iconKey: iconKey ?? this.iconKey,
      colorHex: colorHex ?? this.colorHex,
      isIncome: isIncome ?? this.isIncome,
      monthlyBudgetCents: clearBudget
          ? null
          : (monthlyBudgetCents ?? this.monthlyBudgetCents),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CategoryModel &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          iconKey == other.iconKey &&
          colorHex == other.colorHex &&
          isIncome == other.isIncome &&
          monthlyBudgetCents == other.monthlyBudgetCents;

  @override
  int get hashCode =>
      Object.hash(id, name, iconKey, colorHex, isIncome, monthlyBudgetCents);
}
