import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/utils/date_range_utils.dart';
import '../../../analytics/domain/analytics_summary.dart';
import '../../domain/models/category_model.dart';
import '../../domain/models/transaction_filter.dart';
import '../../domain/models/transaction_model.dart';
import '../../domain/repositories/finance_repository.dart';

/// Central reactive controller coordinating Drift streams, filtering,
/// analytics computations, and transaction CRUD actions.
class FinanceController extends ChangeNotifier {
  FinanceController(this._repository) {
    _categoriesSub = _repository.watchCategories().listen(
      (data) {
        _categories = data;
        _categoriesLoaded = true;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (Object err) {
        _errorMessage = 'Failed to load categories: $err';
        notifyListeners();
      },
    );

    _transactionsSub = _repository.watchTransactions().listen(
      (data) {
        _transactions = data;
        _transactionsLoaded = true;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (Object err) {
        _errorMessage = 'Failed to load transactions: $err';
        notifyListeners();
      },
    );
  }

  final FinanceRepository _repository;
  StreamSubscription<List<CategoryModel>>? _categoriesSub;
  StreamSubscription<List<TransactionModel>>? _transactionsSub;

  List<CategoryModel> _categories = const [];
  List<TransactionModel> _transactions = const [];
  bool _categoriesLoaded = false;
  bool _transactionsLoaded = false;
  String? _errorMessage;

  AnalyticsPeriod _selectedPeriod = AnalyticsPeriod.thisMonth;
  TransactionFilter _filter = const TransactionFilter();

  bool get isLoading => !_categoriesLoaded || !_transactionsLoaded;
  String? get errorMessage => _errorMessage;

  List<CategoryModel> get categories => List.unmodifiable(_categories);

  List<CategoryModel> categoriesForType(TransactionType type) {
    final wantIncome = type == TransactionType.income;
    return _categories.where((c) => c.isIncome == wantIncome).toList();
  }

  List<TransactionModel> get allTransactions =>
      List.unmodifiable(_transactions);

  AnalyticsPeriod get selectedPeriod => _selectedPeriod;
  TransactionFilter get filter => _filter;

  DateRangeWindow get activeWindow =>
      DateRangeUtils.windowFor(_selectedPeriod);

  /// Transactions matching the active ledger filter.
  List<TransactionModel> get filteredTransactions {
    return _transactions.where(_filter.matches).toList();
  }

  /// Overall net balance across all recorded transactions.
  int get totalLifetimeBalanceCents {
    var total = 0;
    for (final tx in _transactions) {
      total += tx.signedAmountCents;
    }
    return total;
  }

  /// Analytics snapshot for the currently selected [AnalyticsPeriod].
  AnalyticsSummary get activeAnalytics {
    return AnalyticsSummary.compute(
      allTransactions: _transactions,
      window: activeWindow,
    );
  }

  /// Current calendar month analytics (used on Dashboard & Budget progress).
  AnalyticsSummary get currentMonthAnalytics {
    return AnalyticsSummary.compute(
      allTransactions: _transactions,
      window: DateRangeUtils.windowFor(AnalyticsPeriod.thisMonth),
    );
  }

  /// Total monthly budget across all expense categories that define a limit.
  int get totalMonthlyBudgetCents {
    var sum = 0;
    for (final cat in _categories) {
      if (!cat.isIncome && cat.monthlyBudgetCents != null) {
        sum += cat.monthlyBudgetCents!;
      }
    }
    return sum;
  }

  void setPeriod(AnalyticsPeriod period) {
    if (_selectedPeriod == period) return;
    _selectedPeriod = period;
    notifyListeners();
  }

  void updateFilter(TransactionFilter next) {
    _filter = next;
    notifyListeners();
  }

  void clearFilters() {
    _filter = const TransactionFilter();
    notifyListeners();
  }

  Future<int> addTransaction(TransactionDraft draft) {
    return _repository.addTransaction(draft);
  }

  Future<void> updateTransaction(TransactionDraft draft) {
    return _repository.updateTransaction(draft);
  }

  Future<void> deleteTransaction(int id) {
    return _repository.deleteTransaction(id);
  }

  Future<void> restoreTransaction(TransactionModel tx) {
    return _repository.addTransaction(
      TransactionDraft(
        title: tx.title,
        amountCents: tx.amountCents,
        type: tx.type,
        categoryId: tx.category.id,
        occurredAt: tx.occurredAt,
        paymentMethod: tx.paymentMethod,
        notes: tx.notes,
      ),
    );
  }

  Future<void> updateCategoryBudget(int categoryId, int? monthlyBudgetCents) {
    return _repository.updateCategoryBudget(categoryId, monthlyBudgetCents);
  }

  Future<int> seedSampleData() {
    return _repository.seedSampleTransactions();
  }

  Future<void> clearAllTransactions() {
    return _repository.clearAllTransactions();
  }

  Future<List<TransactionModel>> fetchTransactionsForWindow(
    DateRangeWindow window, {
    TransactionType? type,
  }) {
    return _repository.getTransactionsInRange(
      start: window.start,
      endExclusive: window.endExclusive,
      type: type,
    );
  }

  @override
  void dispose() {
    _categoriesSub?.cancel();
    _transactionsSub?.cancel();
    super.dispose();
  }
}
