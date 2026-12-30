import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/category_palette.dart';
import '../../../../core/utils/date_range_utils.dart';
import '../../domain/models/category_model.dart';
import '../../domain/models/transaction_filter.dart';
import '../../domain/models/transaction_model.dart';

/// Search bar and filter chips for narrowing transactions in the ledger.
class FilterBar extends StatefulWidget {
  const FilterBar({
    super.key,
    required this.filter,
    required this.categories,
    required this.onFilterChanged,
    required this.onClearFilters,
  });

  final TransactionFilter filter;
  final List<CategoryModel> categories;
  final ValueChanged<TransactionFilter> onFilterChanged;
  final VoidCallback onClearFilters;

  @override
  State<FilterBar> createState() => _FilterBarState();
}

class _FilterBarState extends State<FilterBar> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.filter.searchQuery);
  }

  @override
  void didUpdateWidget(covariant FilterBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.filter.searchQuery != _searchController.text) {
      _searchController.text = widget.filter.searchQuery;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final initialRange =
        (widget.filter.startDate != null && widget.filter.endExclusive != null)
        ? DateTimeRange(
            start: widget.filter.startDate!,
            end: widget.filter.endExclusive!.subtract(const Duration(days: 1)),
          )
        : DateTimeRange(
            start: DateRangeUtils.startOfMonth(now),
            end: now,
          );

    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2015, 1, 1),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: initialRange,
    );
    if (picked != null) {
      final window = DateRangeUtils.customWindow(picked.start, picked.end);
      widget.onFilterChanged(
        widget.filter.copyWith(
          startDate: window.start,
          endExclusive: window.endExclusive,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final filter = widget.filter;
    final hasDateRange = filter.startDate != null && filter.endExclusive != null;
    final dateLabel = hasDateRange
        ? '${DateRangeUtils.monthDay.format(filter.startDate!)} - ${DateRangeUtils.monthDay.format(filter.endExclusive!.subtract(const Duration(days: 1)))}'
        : 'Date Range';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const Key('ledger_search_field'),
          controller: _searchController,
          decoration: InputDecoration(
            hintText: 'Search by title, category, or notes...',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    tooltip: 'Clear search',
                    onPressed: () {
                      _searchController.clear();
                      widget.onFilterChanged(filter.copyWith(searchQuery: ''));
                    },
                    icon: const Icon(Icons.close_rounded),
                  )
                : null,
          ),
          onChanged: (value) =>
              widget.onFilterChanged(filter.copyWith(searchQuery: value)),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              FilterChip(
                label: const Text('Expenses'),
                selected: filter.type == TransactionType.expense,
                onSelected: (selected) {
                  widget.onFilterChanged(
                    selected
                        ? filter.copyWith(type: TransactionType.expense)
                        : filter.copyWith(clearType: true),
                  );
                },
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('Income'),
                selected: filter.type == TransactionType.income,
                onSelected: (selected) {
                  widget.onFilterChanged(
                    selected
                        ? filter.copyWith(type: TransactionType.income)
                        : filter.copyWith(clearType: true),
                  );
                },
              ),
              const SizedBox(width: 8),
              ActionChip(
                avatar: const Icon(Icons.date_range_rounded, size: 16),
                label: Text(dateLabel),
                onPressed: _pickDateRange,
              ),
              if (hasDateRange) ...[
                const SizedBox(width: 4),
                IconButton(
                  tooltip: 'Clear date range',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => widget.onFilterChanged(
                    filter.copyWith(
                      clearStartDate: true,
                      clearEndExclusive: true,
                    ),
                  ),
                  icon: const Icon(Icons.close_rounded, size: 18),
                ),
              ],
              const SizedBox(width: 8),
              ...widget.categories.map((cat) {
                final selected = filter.categoryId == cat.id;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    selected: selected,
                    avatar: Icon(
                      CategoryPalette.iconFor(cat.iconKey),
                      size: 15,
                      color: CategoryPalette.colorFromHex(cat.colorHex),
                    ),
                    label: Text(cat.name),
                    onSelected: (isSelected) {
                      widget.onFilterChanged(
                        isSelected
                            ? filter.copyWith(categoryId: cat.id)
                            : filter.copyWith(clearCategory: true),
                      );
                    },
                  ),
                );
              }),
              if (filter.hasActiveFilters)
                TextButton.icon(
                  onPressed: widget.onClearFilters,
                  icon: const Icon(Icons.filter_alt_off_rounded, size: 18),
                  label: const Text('Reset'),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
