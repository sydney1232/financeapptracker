import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/category_palette.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../domain/analytics_summary.dart';

/// Interactive fl_chart donut chart showing spending distribution by category.
///
/// Tapping any slice or legend item highlights the slice and displays its
/// exact total and share in the center readout.
class CategoryDonutChart extends StatefulWidget {
  const CategoryDonutChart({
    super.key,
    required this.breakdowns,
    required this.totalExpenseCents,
    this.compact = false,
  });

  final List<CategoryBreakdown> breakdowns;
  final int totalExpenseCents;
  final bool compact;

  @override
  State<CategoryDonutChart> createState() => _CategoryDonutChartState();
}

class _CategoryDonutChartState extends State<CategoryDonutChart> {
  int _touchedIndex = -1;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (widget.breakdowns.isEmpty || widget.totalExpenseCents <= 0) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Center(
          child: Text(
            'Add expenses to visualize category breakdown.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    final validIndex =
        (_touchedIndex >= 0 && _touchedIndex < widget.breakdowns.length)
        ? _touchedIndex
        : -1;
    final focused = validIndex >= 0 ? widget.breakdowns[validIndex] : null;
    final chartSize = widget.compact ? 190.0 : 220.0;

    return Column(
      children: [
        SizedBox(
          height: chartSize,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  pieTouchData: PieTouchData(
                    touchCallback: (event, response) {
                      if (!event.isInterestedForInteractions ||
                          response == null ||
                          response.touchedSection == null) {
                        return;
                      }
                      final idx = response.touchedSection!.touchedSectionIndex;
                      if (idx != _touchedIndex) {
                        setState(() {
                          _touchedIndex = idx == _touchedIndex ? -1 : idx;
                        });
                      }
                    },
                  ),
                  sectionsSpace: 3,
                  centerSpaceRadius: widget.compact ? 56 : 66,
                  startDegreeOffset: -90,
                  sections: [
                    for (var i = 0; i < widget.breakdowns.length; i++)
                      _buildSection(
                        widget.breakdowns[i],
                        isSelected: i == validIndex,
                      ),
                  ],
                ),
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
              ),
              IgnorePointer(
                child: SizedBox(
                  width: widget.compact ? 104 : 122,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        focused?.category.name ?? 'Total Spent',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          CurrencyFormatter.formatCents(
                            focused?.totalCents ?? widget.totalExpenseCents,
                          ),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (focused != null)
                        Text(
                          '${focused.percentage.toStringAsFixed(1)}%',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: CategoryPalette.colorFromHex(
                              focused.category.colorHex,
                            ),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < widget.breakdowns.length; i++)
              _LegendChip(
                breakdown: widget.breakdowns[i],
                selected: i == validIndex,
                onTap: () {
                  setState(() {
                    _touchedIndex = _touchedIndex == i ? -1 : i;
                  });
                },
              ),
          ],
        ),
      ],
    );
  }

  PieChartSectionData _buildSection(
    CategoryBreakdown item, {
    required bool isSelected,
  }) {
    final color = CategoryPalette.colorFromHex(item.category.colorHex);
    return PieChartSectionData(
      color: color,
      value: item.totalCents.toDouble(),
      title: item.percentage >= 8
          ? '${item.percentage.toStringAsFixed(0)}%'
          : '',
      radius: isSelected ? 40 : 32,
      titleStyle: const TextStyle(
        color: Colors.white,
        fontSize: 11,
        fontWeight: FontWeight.w700,
      ),
      borderSide: isSelected
          ? const BorderSide(color: Colors.white, width: 2)
          : BorderSide.none,
    );
  }
}

class _LegendChip extends StatelessWidget {
  const _LegendChip({
    required this.breakdown,
    required this.selected,
    required this.onTap,
  });

  final CategoryBreakdown breakdown;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = CategoryPalette.colorFromHex(breakdown.category.colorHex);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? color.withValues(alpha: 0.16)
              : scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? color
                : scheme.outlineVariant.withValues(alpha: 0.45),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text(
              breakdown.category.name,
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '${breakdown.percentage.toStringAsFixed(0)}%',
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
