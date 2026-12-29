import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/categories_table.dart';

part 'categories_dao.g.dart';

@DriftAccessor(tables: [Categories])
class CategoriesDao extends DatabaseAccessor<AppDatabase>
    with _$CategoriesDaoMixin {
  CategoriesDao(super.attachedDatabase);

  Stream<List<Category>> watchAllCategories() {
    return (select(categories)..orderBy([
          (t) => OrderingTerm.asc(t.isIncome),
          (t) => OrderingTerm.asc(t.name),
        ]))
        .watch();
  }

  Future<List<Category>> getAllCategories() {
    return (select(categories)..orderBy([
          (t) => OrderingTerm.asc(t.isIncome),
          (t) => OrderingTerm.asc(t.name),
        ]))
        .get();
  }

  Future<void> updateMonthlyBudget(int categoryId, int? monthlyBudgetCents) {
    return (update(categories)..where((t) => t.id.equals(categoryId))).write(
      CategoriesCompanion(monthlyBudgetCents: Value(monthlyBudgetCents)),
    );
  }

  /// Inserts curated starter categories when the database is freshly created.
  Future<void> seedDefaultCategoriesIfEmpty() async {
    final existing = await (select(categories)..limit(1)).get();
    if (existing.isNotEmpty) return;

    await batch((b) {
      b.insertAll(categories, [
        // Expense categories
        CategoriesCompanion.insert(
          name: 'Food & Dining',
          iconKey: 'restaurant',
          colorHex: 0xFFEA580C,
          monthlyBudgetCents: const Value(55000),
        ),
        CategoriesCompanion.insert(
          name: 'Housing & Rent',
          iconKey: 'home',
          colorHex: 0xFF0F766E,
          monthlyBudgetCents: const Value(140000),
        ),
        CategoriesCompanion.insert(
          name: 'Transportation',
          iconKey: 'directions_car',
          colorHex: 0xFF2563EB,
          monthlyBudgetCents: const Value(25000),
        ),
        CategoriesCompanion.insert(
          name: 'Utilities & Bills',
          iconKey: 'bolt',
          colorHex: 0xFFD97706,
          monthlyBudgetCents: const Value(22000),
        ),
        CategoriesCompanion.insert(
          name: 'Shopping',
          iconKey: 'shopping_bag',
          colorHex: 0xFF9333EA,
          monthlyBudgetCents: const Value(30000),
        ),
        CategoriesCompanion.insert(
          name: 'Health & Wellness',
          iconKey: 'favorite',
          colorHex: 0xFFDC2626,
          monthlyBudgetCents: const Value(18000),
        ),
        CategoriesCompanion.insert(
          name: 'Entertainment',
          iconKey: 'movie',
          colorHex: 0xFFDB2777,
          monthlyBudgetCents: const Value(15000),
        ),
        CategoriesCompanion.insert(
          name: 'Travel',
          iconKey: 'flight',
          colorHex: 0xFF0284C7,
          monthlyBudgetCents: const Value(30000),
        ),
        CategoriesCompanion.insert(
          name: 'Education',
          iconKey: 'school',
          colorHex: 0xFF4F46E5,
          monthlyBudgetCents: const Value(15000),
        ),
        // Income categories
        CategoriesCompanion.insert(
          name: 'Salary & Payroll',
          iconKey: 'payments',
          colorHex: 0xFF15803D,
          isIncome: const Value(true),
        ),
        CategoriesCompanion.insert(
          name: 'Freelance & Side Income',
          iconKey: 'savings',
          colorHex: 0xFF059669,
          isIncome: const Value(true),
        ),
      ]);
    });
  }
}
