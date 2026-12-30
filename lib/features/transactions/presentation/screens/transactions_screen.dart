import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_range_utils.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../domain/models/transaction_model.dart';
import '../controllers/finance_controller.dart';
import '../widgets/filter_bar.dart';
import '../widgets/transaction_tile.dart';

/// Full searchable and filterable transaction ledger grouped by date.
class TransactionsScreen extends StatelessWidget {
  const TransactionsScreen({
    super.key,
    required this.controller,
    required this.onAddTransaction,
    required this.onEditTransaction,
    required this.onDeleteTransaction,
  });

  final FinanceController controller;
  final VoidCallback onAddTransaction;
  final ValueChanged<TransactionModel> onEditTransaction;
  final ValueChanged<TransactionModel> onDeleteTransaction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final items = controller.filteredTransactions;

    var filteredIncome = 0;
    var filteredExpense = 0;
    for (final tx in items) {
      if (tx.isIncome) {
        filteredIncome += tx.amountCents;
      } else {
        filteredExpense += tx.amountCents;
      }
    }

    // Group transactions by calendar day for cleaner scanning.
    final grouped = <DateTime, List<TransactionModel>>{};
    for (final tx in items) {
      final day = DateRangeUtils.startOfDay(tx.occurredAt);
      grouped.putIfAbsent(day, () => []).add(tx);
    }
    final sortedDays = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilterBar(
                  filter: controller.filter,
                  categories: controller.categories,
                  onFilterChanged: controller.updateFilter,
                  onClearFilters: controller.clearFilters,
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _SummaryPill(
                          label: 'Showing',
                          value: '${items.length} entries',
                          valueColor: scheme.onSurface,
                        ),
                        _SummaryPill(
                          label: 'Expenses',
                          value: CurrencyFormatter.formatCents(filteredExpense),
                          valueColor: AppTheme.expenseColor,
                        ),
                        _SummaryPill(
                          label: 'Income',
                          value: CurrencyFormatter.formatCents(filteredIncome),
                          valueColor: AppTheme.incomeColor,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (items.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyStateView(
              icon: controller.filter.hasActiveFilters
                  ? Icons.search_off_rounded
                  : Icons.receipt_long_rounded,
              title: controller.filter.hasActiveFilters
                  ? 'No matching transactions'
                  : 'No transactions yet',
              subtitle: controller.filter.hasActiveFilters
                  ? 'Try adjusting your search query or clearing active filters.'
                  : 'Record your first expense or income to start tracking your cash flow.',
              actionLabel: controller.filter.hasActiveFilters
                  ? 'Clear Filters'
                  : 'Add Transaction',
              onAction: controller.filter.hasActiveFilters
                  ? controller.clearFilters
                  : onAddTransaction,
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
            sliver: SliverList.builder(
              itemCount: sortedDays.length,
              itemBuilder: (context, index) {
                final day = sortedDays[index];
                final dayTxs = grouped[day]!;
                final dayNet = dayTxs.fold<int>(
                  0,
                  (sum, tx) => sum + tx.signedAmountCents,
                );

                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 6,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              DateRangeUtils.shortDate.format(day),
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: scheme.onSurfaceVariant,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              CurrencyFormatter.formatCents(
                                dayNet,
                                showSign: true,
                              ),
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: dayNet >= 0
                                    ? AppTheme.incomeColor
                                    : scheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Card(
                        child: Column(
                          children: [
                            for (var i = 0; i < dayTxs.length; i++) ...[
                              if (i > 0)
                                Divider(
                                  height: 1,
                                  indent: 70,
                                  color: scheme.outlineVariant.withValues(
                                    alpha: 0.4,
                                  ),
                                ),
                              TransactionTile(
                                transaction: dayTxs[i],
                                showDate: false,
                                onTap: () => onEditTransaction(dayTxs[i]),
                                onDelete: () => onDeleteTransaction(dayTxs[i]),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _SummaryPill extends StatelessWidget {
  const _SummaryPill({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
