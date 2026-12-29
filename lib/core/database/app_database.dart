import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'daos/categories_dao.dart';
import 'daos/transactions_dao.dart';
import 'tables/categories_table.dart';
import 'tables/transactions_table.dart';

part 'app_database.g.dart';

/// Application SQLite database powered by Drift.
///
/// Accepts an optional [QueryExecutor] so tests can inject an in-memory
/// database (`NativeDatabase.memory()`).
@DriftDatabase(
  tables: [Categories, Transactions],
  daos: [CategoriesDao, TransactionsDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await categoriesDao.seedDefaultCategoriesIfEmpty();
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      await categoriesDao.seedDefaultCategoriesIfEmpty();
    },
  );

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'finance_tracker_db');
  }
}
