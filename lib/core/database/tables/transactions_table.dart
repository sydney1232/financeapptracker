import 'package:drift/drift.dart';

import 'categories_table.dart';

/// Drift table storing user expenses and income entries.
class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get title => text().withLength(min: 1, max: 120)();

  /// Stored in non-negative integer minor units (cents) to avoid floating-point drift.
  IntColumn get amountCents => integer()();

  @override
  List<String> get customConstraints => const ['CHECK (amount_cents >= 0)'];

  /// Persisted enum name: `'expense'` or `'income'`.
  TextColumn get type => text()();

  IntColumn get categoryId => integer().references(Categories, #id)();

  DateTimeColumn get occurredAt => dateTime()();

  /// Persisted enum name: `'card'`, `'cash'`, `'bankTransfer'`, `'digitalWallet'`.
  TextColumn get paymentMethod =>
      text().withDefault(const Constant('card'))();

  TextColumn get notes => text().nullable()();

  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();
}
