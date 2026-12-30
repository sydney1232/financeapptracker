import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/transactions_dao.dart';
import '../domain/models/category_model.dart';
import '../domain/models/transaction_model.dart';
import '../domain/repositories/finance_repository.dart';

/// Drift-backed implementation of [FinanceRepository].
class DriftFinanceRepository implements FinanceRepository {
  DriftFinanceRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<CategoryModel>> watchCategories() {
    return _db.categoriesDao.watchAllCategories().map(
      (rows) => rows.map(_mapCategory).toList(),
    );
  }

  @override
  Stream<List<TransactionModel>> watchTransactions() {
    return _db.transactionsDao.watchAllWithCategory().map(
      (rows) => rows.map(_mapTransaction).toList(),
    );
  }

  @override
  Future<List<TransactionModel>> getTransactionsInRange({
    DateTime? start,
    DateTime? endExclusive,
    TransactionType? type,
  }) async {
    final rows = await _db.transactionsDao.getInRangeWithCategory(
      start: start,
      endExclusive: endExclusive,
      type: type?.name,
    );
    return rows.map(_mapTransaction).toList();
  }

  @override
  Future<int> addTransaction(TransactionDraft draft) {
    final trimmedNotes = draft.notes?.trim();
    return _db.transactionsDao.insertTransaction(
      TransactionsCompanion.insert(
        title: draft.title.trim(),
        amountCents: draft.amountCents,
        type: draft.type.name,
        categoryId: draft.categoryId,
        occurredAt: draft.occurredAt,
        paymentMethod: Value(draft.paymentMethod.name),
        notes: Value(
          (trimmedNotes == null || trimmedNotes.isEmpty) ? null : trimmedNotes,
        ),
      ),
    );
  }

  @override
  Future<void> updateTransaction(TransactionDraft draft) async {
    final id = draft.id;
    if (id == null) {
      throw ArgumentError('Cannot update a transaction without an ID.');
    }
    final trimmedNotes = draft.notes?.trim();
    await _db.transactionsDao.updateTransactionById(
      id,
      TransactionsCompanion(
        title: Value(draft.title.trim()),
        amountCents: Value(draft.amountCents),
        type: Value(draft.type.name),
        categoryId: Value(draft.categoryId),
        occurredAt: Value(draft.occurredAt),
        paymentMethod: Value(draft.paymentMethod.name),
        notes: Value(
          (trimmedNotes == null || trimmedNotes.isEmpty) ? null : trimmedNotes,
        ),
      ),
    );
  }

  @override
  Future<void> deleteTransaction(int id) async {
    await _db.transactionsDao.deleteTransactionById(id);
  }

  @override
  Future<void> updateCategoryBudget(int categoryId, int? monthlyBudgetCents) {
    return _db.categoriesDao.updateMonthlyBudget(
      categoryId,
      monthlyBudgetCents,
    );
  }

  @override
  Future<void> clearAllTransactions() async {
    await _db.transactionsDao.deleteAllTransactions();
  }

  @override
  Future<int> seedSampleTransactions() async {
    await _db.categoriesDao.seedDefaultCategoriesIfEmpty();
    final categories = await _db.categoriesDao.getAllCategories();
    if (categories.isEmpty) return 0;

    int catId(String name) {
      final match = categories.where((c) => c.name == name);
      if (match.isNotEmpty) return match.first.id;
      return categories.first.id;
    }

    final now = DateTime.now();
    DateTime daysAgo(int days) =>
        DateTime(now.year, now.month, now.day).subtract(Duration(days: days));
    DateTime monthOffset(int monthsBack, int day) =>
        DateTime(now.year, now.month - monthsBack, day.clamp(1, 28));

    final entries = <TransactionsCompanion>[
      // Current month income & expenses
      TransactionsCompanion.insert(
        title: 'Monthly Software Engineering Salary',
        amountCents: 485000,
        type: TransactionType.income.name,
        categoryId: catId('Salary & Payroll'),
        occurredAt: monthOffset(0, 1),
        paymentMethod: Value(PaymentMethod.bankTransfer.name),
        notes: const Value('Direct deposit'),
      ),
      TransactionsCompanion.insert(
        title: 'Flutter Consulting Sprint',
        amountCents: 85000,
        type: TransactionType.income.name,
        categoryId: catId('Freelance & Side Income'),
        occurredAt: daysAgo(6),
        paymentMethod: Value(PaymentMethod.bankTransfer.name),
        notes: const Value('UI architecture audit'),
      ),
      TransactionsCompanion.insert(
        title: 'Apartment Rent',
        amountCents: 135000,
        type: TransactionType.expense.name,
        categoryId: catId('Housing & Rent'),
        occurredAt: monthOffset(0, 2),
        paymentMethod: Value(PaymentMethod.bankTransfer.name),
        notes: const Value('Monthly lease payment'),
      ),
      TransactionsCompanion.insert(
        title: 'Trader Joe\'s Weekly Groceries',
        amountCents: 11450,
        type: TransactionType.expense.name,
        categoryId: catId('Food & Dining'),
        occurredAt: daysAgo(1),
        paymentMethod: Value(PaymentMethod.card.name),
        notes: const Value('Produce, coffee beans, meal prep'),
      ),
      TransactionsCompanion.insert(
        title: 'Artisan Coffee & Lunch',
        amountCents: 2480,
        type: TransactionType.expense.name,
        categoryId: catId('Food & Dining'),
        occurredAt: daysAgo(2),
        paymentMethod: Value(PaymentMethod.digitalWallet.name),
      ),
      TransactionsCompanion.insert(
        title: 'Sushi Dinner with Friends',
        amountCents: 7820,
        type: TransactionType.expense.name,
        categoryId: catId('Food & Dining'),
        occurredAt: daysAgo(5),
        paymentMethod: Value(PaymentMethod.card.name),
      ),
      TransactionsCompanion.insert(
        title: 'City Metro Monthly Pass',
        amountCents: 9500,
        type: TransactionType.expense.name,
        categoryId: catId('Transportation'),
        occurredAt: daysAgo(10),
        paymentMethod: Value(PaymentMethod.digitalWallet.name),
      ),
      TransactionsCompanion.insert(
        title: 'Fuel Refill',
        amountCents: 5430,
        type: TransactionType.expense.name,
        categoryId: catId('Transportation'),
        occurredAt: daysAgo(3),
        paymentMethod: Value(PaymentMethod.card.name),
      ),
      TransactionsCompanion.insert(
        title: 'Electric & Fiber Internet',
        amountCents: 16890,
        type: TransactionType.expense.name,
        categoryId: catId('Utilities & Bills'),
        occurredAt: daysAgo(7),
        paymentMethod: Value(PaymentMethod.bankTransfer.name),
        notes: const Value('Autopay utilities bundle'),
      ),
      TransactionsCompanion.insert(
        title: 'Running Shoes & Gear',
        amountCents: 14200,
        type: TransactionType.expense.name,
        categoryId: catId('Shopping'),
        occurredAt: daysAgo(4),
        paymentMethod: Value(PaymentMethod.card.name),
      ),
      TransactionsCompanion.insert(
        title: 'Gym Membership & Pharmacy',
        amountCents: 6900,
        type: TransactionType.expense.name,
        categoryId: catId('Health & Wellness'),
        occurredAt: daysAgo(8),
        paymentMethod: Value(PaymentMethod.card.name),
      ),
      TransactionsCompanion.insert(
        title: 'Cinema Tickets & Streaming',
        amountCents: 4650,
        type: TransactionType.expense.name,
        categoryId: catId('Entertainment'),
        occurredAt: daysAgo(2),
        paymentMethod: Value(PaymentMethod.digitalWallet.name),
      ),
      TransactionsCompanion.insert(
        title: 'Flutter Architecture Course',
        amountCents: 5900,
        type: TransactionType.expense.name,
        categoryId: catId('Education'),
        occurredAt: daysAgo(9),
        paymentMethod: Value(PaymentMethod.card.name),
      ),

      // 1 month ago
      TransactionsCompanion.insert(
        title: 'Monthly Software Engineering Salary',
        amountCents: 485000,
        type: TransactionType.income.name,
        categoryId: catId('Salary & Payroll'),
        occurredAt: monthOffset(1, 1),
        paymentMethod: Value(PaymentMethod.bankTransfer.name),
      ),
      TransactionsCompanion.insert(
        title: 'Apartment Rent',
        amountCents: 135000,
        type: TransactionType.expense.name,
        categoryId: catId('Housing & Rent'),
        occurredAt: monthOffset(1, 2),
        paymentMethod: Value(PaymentMethod.bankTransfer.name),
      ),
      TransactionsCompanion.insert(
        title: 'Monthly Groceries & Dining',
        amountCents: 46200,
        type: TransactionType.expense.name,
        categoryId: catId('Food & Dining'),
        occurredAt: monthOffset(1, 12),
        paymentMethod: Value(PaymentMethod.card.name),
      ),
      TransactionsCompanion.insert(
        title: 'Weekend Coastal Train Trip',
        amountCents: 22400,
        type: TransactionType.expense.name,
        categoryId: catId('Travel'),
        occurredAt: monthOffset(1, 18),
        paymentMethod: Value(PaymentMethod.card.name),
      ),
      TransactionsCompanion.insert(
        title: 'Utilities & Mobile Plan',
        amountCents: 18500,
        type: TransactionType.expense.name,
        categoryId: catId('Utilities & Bills'),
        occurredAt: monthOffset(1, 9),
        paymentMethod: Value(PaymentMethod.bankTransfer.name),
      ),
      TransactionsCompanion.insert(
        title: 'Mechanical Keyboard',
        amountCents: 16500,
        type: TransactionType.expense.name,
        categoryId: catId('Shopping'),
        occurredAt: monthOffset(1, 21),
        paymentMethod: Value(PaymentMethod.card.name),
      ),

      // 2 months ago
      TransactionsCompanion.insert(
        title: 'Monthly Software Engineering Salary',
        amountCents: 470000,
        type: TransactionType.income.name,
        categoryId: catId('Salary & Payroll'),
        occurredAt: monthOffset(2, 1),
        paymentMethod: Value(PaymentMethod.bankTransfer.name),
      ),
      TransactionsCompanion.insert(
        title: 'UI Design Freelance Bonus',
        amountCents: 60000,
        type: TransactionType.income.name,
        categoryId: catId('Freelance & Side Income'),
        occurredAt: monthOffset(2, 16),
        paymentMethod: Value(PaymentMethod.bankTransfer.name),
      ),
      TransactionsCompanion.insert(
        title: 'Apartment Rent',
        amountCents: 135000,
        type: TransactionType.expense.name,
        categoryId: catId('Housing & Rent'),
        occurredAt: monthOffset(2, 2),
        paymentMethod: Value(PaymentMethod.bankTransfer.name),
      ),
      TransactionsCompanion.insert(
        title: 'Groceries & Cafes',
        amountCents: 49800,
        type: TransactionType.expense.name,
        categoryId: catId('Food & Dining'),
        occurredAt: monthOffset(2, 14),
        paymentMethod: Value(PaymentMethod.card.name),
      ),
      TransactionsCompanion.insert(
        title: 'Transit & Ride Share',
        amountCents: 19200,
        type: TransactionType.expense.name,
        categoryId: catId('Transportation'),
        occurredAt: monthOffset(2, 19),
        paymentMethod: Value(PaymentMethod.digitalWallet.name),
      ),
      TransactionsCompanion.insert(
        title: 'Dental Checkup',
        amountCents: 13500,
        type: TransactionType.expense.name,
        categoryId: catId('Health & Wellness'),
        occurredAt: monthOffset(2, 11),
        paymentMethod: Value(PaymentMethod.card.name),
      ),

      // 3 months ago
      TransactionsCompanion.insert(
        title: 'Monthly Software Engineering Salary',
        amountCents: 470000,
        type: TransactionType.income.name,
        categoryId: catId('Salary & Payroll'),
        occurredAt: monthOffset(3, 1),
        paymentMethod: Value(PaymentMethod.bankTransfer.name),
      ),
      TransactionsCompanion.insert(
        title: 'Apartment Rent',
        amountCents: 135000,
        type: TransactionType.expense.name,
        categoryId: catId('Housing & Rent'),
        occurredAt: monthOffset(3, 2),
        paymentMethod: Value(PaymentMethod.bankTransfer.name),
      ),
      TransactionsCompanion.insert(
        title: 'Groceries & Restaurants',
        amountCents: 41200,
        type: TransactionType.expense.name,
        categoryId: catId('Food & Dining'),
        occurredAt: monthOffset(3, 15),
        paymentMethod: Value(PaymentMethod.card.name),
      ),
      TransactionsCompanion.insert(
        title: 'Utilities & Cloud Subscriptions',
        amountCents: 17900,
        type: TransactionType.expense.name,
        categoryId: catId('Utilities & Bills'),
        occurredAt: monthOffset(3, 8),
        paymentMethod: Value(PaymentMethod.card.name),
      ),
    ];

    await _db.transactionsDao.insertBatch(entries);
    return entries.length;
  }

  CategoryModel _mapCategory(Category row) {
    return CategoryModel(
      id: row.id,
      name: row.name,
      iconKey: row.iconKey,
      colorHex: row.colorHex,
      isIncome: row.isIncome,
      monthlyBudgetCents: row.monthlyBudgetCents,
    );
  }

  TransactionModel _mapTransaction(TransactionWithCategoryRow row) {
    return TransactionModel(
      id: row.transaction.id,
      title: row.transaction.title,
      amountCents: row.transaction.amountCents,
      type: TransactionType.fromStorage(row.transaction.type),
      category: _mapCategory(row.category),
      occurredAt: row.transaction.occurredAt,
      paymentMethod: PaymentMethod.fromStorage(row.transaction.paymentMethod),
      notes: row.transaction.notes,
      createdAt: row.transaction.createdAt,
    );
  }
}
