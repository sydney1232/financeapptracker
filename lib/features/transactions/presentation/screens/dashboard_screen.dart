import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_range_utils.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../analytics/presentation/widgets/category_donut_chart.dart';
import '../../domain/models/transaction_model.dart';
import '../controllers/finance_controller.dart';
import '../widgets/transaction_tile.dart';

/// Executive financial overview combining net balance, monthly budget health,
/// interactive category chart preview, and recent transactions.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.controller,
    required this.onAddTransaction,
    required this.onEditTransaction,
    required this.onDeleteTransaction,
    required this.onSeeAllTransactions,
    required this.onOpenAnalytics,
    required this.onSeedSampleData,
  });

  final FinanceController controller;
  final VoidCallback onAddTransaction;
  final ValueChanged<TransactionModel> onEditTransaction;
  final ValueChanged<TransactionModel> onDeleteTransaction;
  final VoidCallback onSeeAllTransactions;
  final VoidCallback onOpenAnalytics;
  final VoidCallback onSeedSampleData;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final monthSummary = controller.currentMonthAnalytics;
    final lifetimeBalance = controller.totalLifetimeBalanceCents;
    final totalBudget = controller.totalMonthlyBudgetCents;
    final budgetRatio = totalBudget > 0
        ? monthSummary.totalExpenseCents / totalBudget
        : 0.0;
    final recent = controller.allTransactions.take(6).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        // Hero Net Balance Card
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                scheme.primary,
                Color.lerp(scheme.primary, scheme.tertiary, 0.45) ??
                    scheme.primary,
              ],
            ),
            borderRadius: BorderRadius.circular(22),
          ),
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Total Net Balance',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: scheme.onPrimary.withValues(alpha: 0.85),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.onPrimary.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      DateRangeUtils.monthYear.format(DateTime.now()),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  CurrencyFormatter.formatCents(lifetimeBalance),
                  style: theme.textTheme.displaySmall?.copyWith(
                    color: scheme.onPrimary,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.8,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _HeroFlowStat(
                      icon: Icons.arrow_downward_rounded,
                      label: 'Month Income',
                      value: CurrencyFormatter.formatCents(
                        monthSummary.totalIncomeCents,
                      ),
                      textColor: scheme.onPrimary,
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 36,
                    color: scheme.onPrimary.withValues(alpha: 0.2),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: _HeroFlowStat(
                      icon: Icons.arrow_upward_rounded,
                      label: 'Month Expenses',
                      value: CurrencyFormatter.formatCents(
                        monthSummary.totalExpenseCents,
                      ),
                      textColor: scheme.onPrimary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Quick demo data banner when database has no transactions yet
        if (controller.allTransactions.isEmpty) ...[
          Card(
            color: scheme.secondaryContainer.withValues(alpha: 0.55),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    Icons.auto_awesome_rounded,
                    color: scheme.onSecondaryContainer,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Exploring this portfolio app?',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: scheme.onSecondaryContainer,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Load realistic 4-month sample transactions to test charts and PDF/CSV exports immediately.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSecondaryContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonal(
                    key: const Key('load_demo_data_button'),
                    onPressed: onSeedSampleData,
                    child: const Text('Load Demo'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
        ],

        // Monthly Budget Progress Card
        if (totalBudget > 0) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Monthly Budget Health',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${(budgetRatio * 100).toStringAsFixed(0)}% used',
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: budgetRatio > 1.0
                              ? AppTheme.expenseColor
                              : budgetRatio > 0.8
                              ? AppTheme.warningColor
                              : AppTheme.incomeColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      minHeight: 9,
                      value: budgetRatio.clamp(0.0, 1.0),
                      backgroundColor: scheme.surfaceContainerHighest,
                      color: budgetRatio > 1.0
                          ? AppTheme.expenseColor
                          : budgetRatio > 0.8
                          ? AppTheme.warningColor
                          : scheme.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Spent ${CurrencyFormatter.formatCents(monthSummary.totalExpenseCents)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        'Budget ${CurrencyFormatter.formatCents(totalBudget)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
        ],

        // Interactive Category Breakdown Preview Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'This Month Breakdown',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    TextButton(
                      onPressed: onOpenAnalytics,
                      child: const Text('Full Analytics'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                CategoryDonutChart(
                  breakdowns: monthSummary.categoryBreakdowns,
                  totalExpenseCents: monthSummary.totalExpenseCents,
                  compact: true,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),

        // Recent Transactions Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Recent Transactions',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (controller.allTransactions.isNotEmpty)
              TextButton(
                onPressed: onSeeAllTransactions,
                child: const Text('See All'),
              ),
          ],
        ),
        const SizedBox(height: 6),

        if (recent.isEmpty)
          Card(
            child: EmptyStateView(
              icon: Icons.account_balance_wallet_outlined,
              title: 'No expenses tracked yet',
              subtitle:
                  'Tap the button below to record your first expense or income.',
              actionLabel: 'Add Expense',
              onAction: onAddTransaction,
            ),
          )
        else
          Card(
            child: Column(
              children: [
                for (var i = 0; i < recent.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      indent: 70,
                      color: scheme.outlineVariant.withValues(alpha: 0.4),
                    ),
                  TransactionTile(
                    transaction: recent[i],
                    onTap: () => onEditTransaction(recent[i]),
                    onDelete: () => onDeleteTransaction(recent[i]),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _HeroFlowStat extends StatelessWidget {
  const _HeroFlowStat({
    required this.icon,
    required this.label,
    required this.value,
    required this.textColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: textColor.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: textColor),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: textColor.withValues(alpha: 0.8),
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: textColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
