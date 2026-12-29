import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/categories_table.dart';
import '../tables/transactions_table.dart';

part 'transactions_dao.g.dart';

/// Joined Drift query projection combining a [Transaction] with its [Category].
class TransactionWithCategoryRow {
  const TransactionWithCategoryRow({
    required this.transaction,
    required this.category,
  });

  final Transaction transaction;
  final Category category;
}

@DriftAccessor(tables: [Transactions, Categories])
class TransactionsDao extends DatabaseAccessor<AppDatabase>
    with _$TransactionsDaoMixin {
  TransactionsDao(super.attachedDatabase);

  JoinedSelectStatement<HasResultSet, dynamic> _joinedBaseQuery() {
    return select(transactions).join([
      innerJoin(categories, categories.id.equalsExp(transactions.categoryId)),
    ]);
  }

  TransactionWithCategoryRow _mapRow(TypedResult row) {
    return TransactionWithCategoryRow(
      transaction: row.readTable(transactions),
      category: row.readTable(categories),
    );
  }

  /// Reactive stream of all transactions with their linked categories,
  /// ordered newest-first.
  Stream<List<TransactionWithCategoryRow>> watchAllWithCategory() {
    final query = _joinedBaseQuery()
      ..orderBy([
        OrderingTerm.desc(transactions.occurredAt),
        OrderingTerm.desc(transactions.id),
      ]);

    return query.watch().map((rows) => rows.map(_mapRow).toList());
  }

  /// One-shot query for transactions filtered by date window and optional type.
  Future<List<TransactionWithCategoryRow>> getInRangeWithCategory({
    DateTime? start,
    DateTime? endExclusive,
    String? type,
  }) async {
    final query = _joinedBaseQuery();

    if (start != null) {
      query.where(transactions.occurredAt.isBiggerOrEqualValue(start));
    }
    if (endExclusive != null) {
      query.where(transactions.occurredAt.isSmallerThanValue(endExclusive));
    }
    if (type != null) {
      query.where(transactions.type.equals(type));
    }

    query.orderBy([
      OrderingTerm.desc(transactions.occurredAt),
      OrderingTerm.desc(transactions.id),
    ]);

    final rows = await query.get();
    return rows.map(_mapRow).toList();
  }

  Future<int> insertTransaction(TransactionsCompanion entry) {
    return into(transactions).insert(entry);
  }

  Future<int> updateTransactionById(int id, TransactionsCompanion entry) {
    return (update(transactions)..where((t) => t.id.equals(id))).write(entry);
  }

  Future<int> deleteTransactionById(int id) {
    return (delete(transactions)..where((t) => t.id.equals(id))).go();
  }

  Future<void> insertBatch(List<TransactionsCompanion> entries) {
    return batch((b) => b.insertAll(transactions, entries));
  }

  Future<int> deleteAllTransactions() {
    return delete(transactions).go();
  }
}
