import '../models/category_model.dart';
import '../models/transaction_model.dart';

/// Repository contract decoupling business/UI logic from Drift persistence.
abstract interface class FinanceRepository {
  /// Reactive stream of all categories ordered by type and name.
  Stream<List<CategoryModel>> watchCategories();

  /// Reactive stream of all transactions hydrated with their category,
  /// ordered newest-first.
  Stream<List<TransactionModel>> watchTransactions();

  /// One-shot fetch of transactions within an optional date window.
  Future<List<TransactionModel>> getTransactionsInRange({
    DateTime? start,
    DateTime? endExclusive,
    TransactionType? type,
  });

  /// Creates a new transaction and returns its generated row ID.
  Future<int> addTransaction(TransactionDraft draft);

  /// Updates an existing transaction (requires `draft.id != null`).
  Future<void> updateTransaction(TransactionDraft draft);

  /// Deletes a transaction by [id].
  Future<void> deleteTransaction(int id);

  /// Updates the monthly budget (in cents, or null to clear) for a category.
  Future<void> updateCategoryBudget(int categoryId, int? monthlyBudgetCents);

  /// Populates realistic sample transactions for portfolio demos.
  Future<int> seedSampleTransactions();

  /// Removes all transactions while preserving default categories.
  Future<void> clearAllTransactions();
}
