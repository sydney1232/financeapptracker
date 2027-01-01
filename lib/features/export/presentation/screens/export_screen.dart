import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_range_utils.dart';
import '../../../transactions/domain/models/transaction_model.dart';
import '../../../transactions/presentation/controllers/finance_controller.dart';
import '../../domain/export_options.dart';
import '../../domain/export_result.dart';
import '../../services/export_coordinator.dart';

/// Reports, PDF/CSV export hub, and workspace settings screen.
class ExportScreen extends StatefulWidget {
  const ExportScreen({
    super.key,
    required this.controller,
    required this.exportCoordinator,
    required this.themeMode,
    required this.onThemeModeChanged,
    required this.onSeedSampleData,
    required this.onClearAllData,
  });

  final FinanceController controller;
  final ExportCoordinator exportCoordinator;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final VoidCallback onSeedSampleData;
  final VoidCallback onClearAllData;

  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends State<ExportScreen> {
  AnalyticsPeriod _period = AnalyticsPeriod.thisMonth;
  DateRangeWindow? _customWindow;
  TransactionType? _typeFilter;
  ExportFormat? _exportingFormat;
  ExportResult? _lastResult;

  DateRangeWindow get _effectiveWindow =>
      _customWindow ?? DateRangeUtils.windowFor(_period);

  List<TransactionModel> get _previewTransactions {
    final window = _effectiveWindow;
    return widget.controller.allTransactions.where((tx) {
      if (!window.contains(tx.occurredAt)) return false;
      if (_typeFilter != null && tx.type != _typeFilter) return false;
      return true;
    }).toList();
  }

  Future<void> _pickCustomRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2015, 1, 1),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: DateTimeRange(
        start: _effectiveWindow.start,
        end: _effectiveWindow.endInclusive.isAfter(now)
            ? now
            : _effectiveWindow.endInclusive,
      ),
    );
    if (picked != null) {
      setState(() {
        _customWindow = DateRangeUtils.customWindow(picked.start, picked.end);
      });
    }
  }

  Future<void> _runExport(ExportFormat format, {required bool share}) async {
    if (_exportingFormat != null) return;
    setState(() => _exportingFormat = format);

    try {
      final options = ExportOptions(
        format: format,
        window: _effectiveWindow,
        typeFilter: _typeFilter,
      );
      final result = await widget.exportCoordinator.generateExport(
        transactions: widget.controller.allTransactions,
        options: options,
      );

      if (!mounted) return;
      setState(() => _lastResult = result);

      if (share) {
        try {
          await widget.exportCoordinator.shareExport(result);
        } catch (_) {
          // Graceful fallback if platform share dialog is unavailable.
        }
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Exported ${result.fileName} (${result.readableSize})',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Export failed: $err'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _exportingFormat = null);
      }
    }
  }

  Future<void> _confirmClearAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear all transactions?'),
        content: const Text(
          'This removes every recorded expense and income entry while preserving your categories and budgets.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      widget.onClearAllData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final preview = _previewTransactions;

    var incomeTotal = 0;
    var expenseTotal = 0;
    for (final tx in preview) {
      if (tx.isIncome) {
        incomeTotal += tx.amountCents;
      } else {
        expenseTotal += tx.amountCents;
      }
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        // Report Scope Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Report Parameters',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Choose the date range and transaction types to include in your PDF statement or CSV spreadsheet.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Date Range',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final p in AnalyticsPeriod.values)
                      ChoiceChip(
                        label: Text(p.label),
                        selected: _customWindow == null && _period == p,
                        onSelected: (_) {
                          setState(() {
                            _customWindow = null;
                            _period = p;
                          });
                        },
                      ),
                    ActionChip(
                      avatar: const Icon(Icons.date_range_rounded, size: 16),
                      label: Text(
                        _customWindow != null
                            ? _customWindow!.label
                            : 'Custom Range',
                      ),
                      onPressed: _pickCustomRange,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'Include',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                SegmentedButton<TransactionType?>(
                  segments: const [
                    ButtonSegment(value: null, label: Text('All')),
                    ButtonSegment(
                      value: TransactionType.expense,
                      label: Text('Expenses'),
                    ),
                    ButtonSegment(
                      value: TransactionType.income,
                      label: Text('Income'),
                    ),
                  ],
                  selected: {_typeFilter},
                  onSelectionChanged: (set) =>
                      setState(() => _typeFilter = set.first),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Live Export Preview Card
        Card(
          color: scheme.primaryContainer.withValues(alpha: 0.35),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Export Preview',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      _effectiveWindow.label,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _PreviewMetric(
                      label: 'Transactions',
                      value: '${preview.length}',
                    ),
                    _PreviewMetric(
                      label: 'Income',
                      value: CurrencyFormatter.formatCents(incomeTotal),
                      color: AppTheme.incomeColor,
                    ),
                    _PreviewMetric(
                      label: 'Expenses',
                      value: CurrencyFormatter.formatCents(expenseTotal),
                      color: AppTheme.expenseColor,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Export Format Action Cards
        Row(
          children: [
            Expanded(
              child: _ExportActionCard(
                key: const Key('export_pdf_card'),
                icon: Icons.picture_as_pdf_rounded,
                accentColor: AppTheme.expenseColor,
                title: 'PDF Report',
                subtitle: 'Formatted summary, category table & ledger',
                isBusy: _exportingFormat == ExportFormat.pdf,
                onExport: () => _runExport(ExportFormat.pdf, share: true),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _ExportActionCard(
                key: const Key('export_csv_card'),
                icon: Icons.table_chart_rounded,
                accentColor: AppTheme.incomeColor,
                title: 'CSV File',
                subtitle: 'RFC-4180 spreadsheet for Excel & Sheets',
                isBusy: _exportingFormat == ExportFormat.csv,
                onExport: () => _runExport(ExportFormat.csv, share: true),
              ),
            ),
          ],
        ),

        // Last Generated File Status
        if (_lastResult != null) ...[
          const SizedBox(height: 14),
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              leading: CircleAvatar(
                backgroundColor: scheme.primaryContainer,
                child: Icon(
                  _lastResult!.format == ExportFormat.pdf
                      ? Icons.picture_as_pdf_rounded
                      : Icons.table_chart_rounded,
                  color: scheme.onPrimaryContainer,
                ),
              ),
              title: Text(
                _lastResult!.fileName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                '${_lastResult!.recordCount} rows • ${_lastResult!.readableSize}\n${_lastResult!.filePath}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
              trailing: IconButton(
                tooltip: 'Share file',
                onPressed: () =>
                    widget.exportCoordinator.shareExport(_lastResult!),
                icon: const Icon(Icons.share_rounded),
              ),
            ),
          ),
        ],

        const SizedBox(height: 20),

        // Appearance & Data Management Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Appearance & Demo Data',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(
                      value: ThemeMode.system,
                      icon: Icon(Icons.brightness_auto_rounded, size: 16),
                      label: Text('System'),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      icon: Icon(Icons.light_mode_rounded, size: 16),
                      label: Text('Light'),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      icon: Icon(Icons.dark_mode_rounded, size: 16),
                      label: Text('Dark'),
                    ),
                  ],
                  selected: {widget.themeMode},
                  onSelectionChanged: (set) =>
                      widget.onThemeModeChanged(set.first),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: widget.onSeedSampleData,
                        icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                        label: const Text('Seed Demo Data'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: widget.controller.allTransactions.isEmpty
                            ? null
                            : _confirmClearAll,
                        icon: Icon(
                          Icons.delete_sweep_rounded,
                          size: 18,
                          color: widget.controller.allTransactions.isEmpty
                              ? null
                              : scheme.error,
                        ),
                        label: const Text('Clear Data'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PreviewMetric extends StatelessWidget {
  const _PreviewMetric({
    required this.label,
    required this.value,
    this.color,
  });

  final String label;
  final String value;
  final Color? color;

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
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _ExportActionCard extends StatelessWidget {
  const _ExportActionCard({
    super.key,
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.subtitle,
    required this.isBusy,
    required this.onExport,
  });

  final IconData icon;
  final Color accentColor;
  final String title;
  final String subtitle;
  final bool isBusy;
  final VoidCallback onExport;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: accentColor, size: 24),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: isBusy ? null : onExport,
                child: isBusy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Export'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
