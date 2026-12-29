import 'package:drift/drift.dart';

/// Drift table storing expense and income categories with optional monthly budgets.
class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get name => text().withLength(min: 1, max: 60)();

  /// Stable string key resolved via `CategoryPalette.iconFor`.
  TextColumn get iconKey => text()();

  /// ARGB 32-bit color value (e.g., `0xFF0F766E`).
  IntColumn get colorHex => integer()();

  BoolColumn get isIncome => boolean().withDefault(const Constant(false))();

  /// Optional monthly budget target stored in integer cents.
  IntColumn get monthlyBudgetCents => integer().nullable()();
}
