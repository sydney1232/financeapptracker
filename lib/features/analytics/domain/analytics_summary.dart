import 'package:flutter/foundation.dart';

import '../../../core/utils/date_range_utils.dart';
import '../../transactions/domain/models/category_model.dart';
import '../../transactions/domain/models/transaction_model.dart';

/// Spending total and percentage share for a single category.
@immutable
class CategoryBreakdown {
  const CategoryBreakdown({
    required this.category,
    required this.totalCents,
    required this.transactionCount,
    required this.percentage,
  });

  final CategoryModel category;
  final int totalCents;
  final int transactionCount;

  /// Share in [0, 100].
  final double percentage;

  double? get budgetUsageRatio {
    final budget = category.monthlyBudgetCents;
    if (budget == null || budget <= 0) return null;
    return totalCents / budget;
  }

  bool get isOverBudget {
    final ratio = budgetUsageRatio;
    return ratio != null && ratio > 1.0;
  }
}

/// Daily expense aggregate for trend line charts.
@immutable
class DailySpendPoint {
  const DailySpendPoint({required this.date, required this.expenseCents});

  final DateTime date;
  final int expenseCents;
}

/// Monthly income vs. expense aggregate for grouped bar charts.
@immutable
class MonthlyCashFlow {
  const MonthlyCashFlow({
    required this.month,
    required this.incomeCents,
    required this.expenseCents,
  });

  final DateTime month;
  final int incomeCents;
  final int expenseCents;

  int get netCents => incomeCents - expenseCents;
}

/// Pure domain analytics snapshot computed from a list of transactions.
@immutable
class AnalyticsSummary {
  const AnalyticsSummary({
    required this.window,
    required this.totalIncomeCents,
    required this.totalExpenseCents,
    required this.transactionCount,
    required this.expenseCount,
    required this.categoryBreakdowns,
    required this.dailyTrend,
    required this.monthlyComparison,
  });

  final DateRangeWindow window;
  final int totalIncomeCents;
  final int totalExpenseCents;
  final int transactionCount;
  final int expenseCount;
  final List<CategoryBreakdown> categoryBreakdowns;
  final List<DailySpendPoint> dailyTrend;
  final List<MonthlyCashFlow> monthlyComparison;

  int get netBalanceCents => totalIncomeCents - totalExpenseCents;

  double get savingsRatePercent {
    if (totalIncomeCents <= 0) return 0;
    return ((netBalanceCents / totalIncomeCents) * 100).clamp(-999, 100);
  }

  int get averageExpenseCents =>
      expenseCount == 0 ? 0 : (totalExpenseCents / expenseCount).round();

  /// Computes a complete [AnalyticsSummary] from [allTransactions] for [window].
  factory AnalyticsSummary.compute({
    required List<TransactionModel> allTransactions,
    required DateRangeWindow window,
    int comparisonMonths = 6,
    DateTime? anchor,
  }) {
    final inWindow = allTransactions
        .where((tx) => window.contains(tx.occurredAt))
        .toList();

    var totalIncome = 0;
    var totalExpense = 0;
    var expenseCount = 0;

    final categoryTotals = <int, int>{};
    final categoryCounts = <int, int>{};
    final categoryLookup = <int, CategoryModel>{};
    final dailyTotals = <DateTime, int>{};

    for (final tx in inWindow) {
      if (tx.isIncome) {
        totalIncome += tx.amountCents;
      } else {
        totalExpense += tx.amountCents;
        expenseCount++;
        final catId = tx.category.id;
        categoryLookup[catId] = tx.category;
        categoryTotals[catId] = (categoryTotals[catId] ?? 0) + tx.amountCents;
        categoryCounts[catId] = (categoryCounts[catId] ?? 0) + 1;

        final day = DateRangeUtils.startOfDay(tx.occurredAt);
        dailyTotals[day] = (dailyTotals[day] ?? 0) + tx.amountCents;
      }
    }

    final breakdowns =
        categoryTotals.entries.map((entry) {
          final pct = totalExpense == 0
              ? 0.0
              : (entry.value / totalExpense) * 100.0;
          return CategoryBreakdown(
            category: categoryLookup[entry.key]!,
            totalCents: entry.value,
            transactionCount: categoryCounts[entry.key] ?? 0,
            percentage: pct,
          );
        }).toList()..sort((a, b) => b.totalCents.compareTo(a.totalCents));

    final dailyPoints =
        dailyTotals.entries
            .map((e) => DailySpendPoint(date: e.key, expenseCents: e.value))
            .toList()
          ..sort((a, b) => a.date.compareTo(b.date));

    // Monthly comparison across the last N months from allTransactions.
    final months = DateRangeUtils.recentMonths(
      comparisonMonths,
      anchor: anchor,
    );
    final monthlyIncome = <DateTime, int>{for (final m in months) m: 0};
    final monthlyExpense = <DateTime, int>{for (final m in months) m: 0};

    for (final tx in allTransactions) {
      final monthKey = DateRangeUtils.startOfMonth(tx.occurredAt);
      if (!monthlyIncome.containsKey(monthKey)) continue;
      if (tx.isIncome) {
        monthlyIncome[monthKey] = (monthlyIncome[monthKey] ?? 0) + tx.amountCents;
      } else {
        monthlyExpense[monthKey] =
            (monthlyExpense[monthKey] ?? 0) + tx.amountCents;
      }
    }

    final comparison = months
        .map(
          (m) => MonthlyCashFlow(
            month: m,
            incomeCents: monthlyIncome[m] ?? 0,
            expenseCents: monthlyExpense[m] ?? 0,
          ),
        )
        .toList();

    return AnalyticsSummary(
      window: window,
      totalIncomeCents: totalIncome,
      totalExpenseCents: totalExpense,
      transactionCount: inWindow.length,
      expenseCount: expenseCount,
      categoryBreakdowns: breakdowns,
      dailyTrend: dailyPoints,
      monthlyComparison: comparison,
    );
  }
}
