import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/category_palette.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../transactions/domain/models/category_model.dart';
import '../../domain/analytics_summary.dart';

/// Displays monthly budget usage bars per expense category with inline budget editing.
class BudgetProgressList extends StatelessWidget {
  const BudgetProgressList({
    super.key,
    required this.categories,
    required this.currentMonthBreakdowns,
    required this.onUpdateBudget,
  });

  final List<CategoryModel> categories;
  final List<CategoryBreakdown> currentMonthBreakdowns;
  final Future<void> Function(int categoryId, int? monthlyBudgetCents)
  onUpdateBudget;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final expenseCategories = categories.where((c) => !c.isIncome).toList();
    final spentByCat = {
      for (final b in currentMonthBreakdowns) b.category.id: b.totalCents,
    };

    if (expenseCategories.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      children: expenseCategories.map((cat) {
        final spent = spentByCat[cat.id] ?? 0;
        final budget = cat.monthlyBudgetCents;
        final ratio = (budget != null && budget > 0) ? spent / budget : 0.0;
        final catColor = CategoryPalette.colorFromHex(cat.colorHex);
        final barColor = ratio > 1.0
            ? AppTheme.expenseColor
            : ratio > 0.8
            ? AppTheme.warningColor
            : catColor;

        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => _showBudgetDialog(context, cat),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        CategoryPalette.iconFor(cat.iconKey),
                        size: 18,
                        color: catColor,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          cat.name,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        budget != null
                            ? '${CurrencyFormatter.formatCents(spent)} / ${CurrencyFormatter.formatCents(budget)}'
                            : '${CurrencyFormatter.formatCents(spent)} • Set budget',
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: ratio > 1.0
                              ? AppTheme.expenseColor
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      minHeight: 7,
                      value: budget == null ? 0 : ratio.clamp(0.0, 1.0),
                      backgroundColor: scheme.surfaceContainerHighest,
                      color: barColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Future<void> _showBudgetDialog(
    BuildContext context,
    CategoryModel category,
  ) async {
    final controller = TextEditingController(
      text: category.monthlyBudgetCents != null
          ? CurrencyFormatter.toPlainDecimal(category.monthlyBudgetCents!)
          : '',
    );

    final result = await showDialog<int?>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${category.name} Budget'),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Monthly limit',
            prefixText: r'$ ',
            hintText: 'Leave blank for no limit',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(-1),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final raw = controller.text.trim();
              if (raw.isEmpty) {
                Navigator.of(context).pop(null);
                return;
              }
              final cents = CurrencyFormatter.parseToCents(raw);
              if (cents != null && cents > 0) {
                Navigator.of(context).pop(cents);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    controller.dispose();
    if (result != -1) {
      await onUpdateBudget(category.id, result);
    }
  }
}
