import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_range_utils.dart';
import '../../../../core/widgets/kpi_card.dart';
import '../../../transactions/presentation/controllers/finance_controller.dart';
import '../widgets/budget_progress_list.dart';
import '../widgets/category_donut_chart.dart';
import '../widgets/monthly_bar_chart.dart';
import '../widgets/spending_trend_chart.dart';

/// Interactive financial analytics hub powered by fl_chart.
class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key, required this.controller});

  final FinanceController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final summary = controller.activeAnalytics;
    final monthSummary = controller.currentMonthAnalytics;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        // Period selector chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: AnalyticsPeriod.values.map((period) {
              final selected = controller.selectedPeriod == period;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(period.label),
                  selected: selected,
                  onSelected: (_) => controller.setPeriod(period),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 14),

        // KPI metrics grid
        Row(
          children: [
            Expanded(
              child: KpiCard(
                label: 'Total Spent',
                value: CurrencyFormatter.formatCents(summary.totalExpenseCents),
                caption: '${summary.expenseCount} expenses',
                icon: Icons.trending_down_rounded,
                accentColor: AppTheme.expenseColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: KpiCard(
                label: 'Avg. Expense',
                value: CurrencyFormatter.formatCents(
                  summary.averageExpenseCents,
                ),
                caption: summary.window.label,
                icon: Icons.analytics_outlined,
                accentColor: scheme.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: KpiCard(
                label: 'Net Cash Flow',
                value: CurrencyFormatter.formatCents(
                  summary.netBalanceCents,
                  showSign: true,
                ),
                caption:
                    'Income ${CurrencyFormatter.formatCents(summary.totalIncomeCents)}',
                icon: Icons.account_balance_wallet_outlined,
                accentColor: summary.netBalanceCents >= 0
                    ? AppTheme.incomeColor
                    : AppTheme.expenseColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: KpiCard(
                label: 'Savings Rate',
                value: '${summary.savingsRatePercent.toStringAsFixed(1)}%',
                caption: summary.totalIncomeCents > 0
                    ? 'Of period income'
                    : 'Add income to track',
                icon: Icons.savings_outlined,
                accentColor: AppTheme.incomeColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Category breakdown donut chart
        _ChartSectionCard(
          title: 'Spending by Category',
          subtitle: 'Tap any slice or label to inspect share (${summary.window.label})',
          child: CategoryDonutChart(
            breakdowns: summary.categoryBreakdowns,
            totalExpenseCents: summary.totalExpenseCents,
          ),
        ),
        const SizedBox(height: 16),

        // Daily spending trend line chart
        _ChartSectionCard(
          title: 'Daily Spending Trend',
          subtitle: 'Touch and scrub points for exact daily totals',
          child: SpendingTrendChart(points: summary.dailyTrend),
        ),
        const SizedBox(height: 16),

        // 6-month income vs expense comparison
        _ChartSectionCard(
          title: '6-Month Cash Flow',
          subtitle: 'Tap bars to compare monthly income against expenses',
          child: MonthlyBarChart(months: summary.monthlyComparison),
        ),
        const SizedBox(height: 16),

        // Monthly category budgets
        _ChartSectionCard(
          title: 'Monthly Category Budgets',
          subtitle: 'Tap a category to adjust its monthly budget limit',
          child: BudgetProgressList(
            categories: controller.categories,
            currentMonthBreakdowns: monthSummary.categoryBreakdowns,
            onUpdateBudget: controller.updateCategoryBudget,
          ),
        ),
      ],
    );
  }
}

class _ChartSectionCard extends StatelessWidget {
  const _ChartSectionCard({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }
}
