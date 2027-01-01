import 'package:material_ui/material_ui.dart';

import '../../features/analytics/presentation/screens/analytics_screen.dart';
import '../../features/export/presentation/screens/export_screen.dart';
import '../../features/export/services/export_coordinator.dart';
import '../../features/transactions/domain/models/transaction_model.dart';
import '../../features/transactions/presentation/controllers/finance_controller.dart';
import '../../features/transactions/presentation/screens/dashboard_screen.dart';
import '../../features/transactions/presentation/screens/transactions_screen.dart';
import '../../features/transactions/presentation/widgets/transaction_form_sheet.dart';

/// Responsive primary navigation shell hosting the four core tabs:
/// Overview, Ledger, Analytics, and Reports/Export.
class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.controller,
    required this.exportCoordinator,
    required this.themeMode,
    required this.onThemeModeChanged,
  });

  final FinanceController controller;
  final ExportCoordinator exportCoordinator;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;

  static const _titles = [
    'LedgerFlow',
    'Transactions',
    'Analytics',
    'Reports & Export',
  ];

  static const _destinations = [
    NavigationDestination(
      icon: Icon(Icons.dashboard_outlined),
      selectedIcon: Icon(Icons.dashboard_rounded),
      label: 'Overview',
    ),
    NavigationDestination(
      icon: Icon(Icons.receipt_long_outlined),
      selectedIcon: Icon(Icons.receipt_long_rounded),
      label: 'Ledger',
    ),
    NavigationDestination(
      icon: Icon(Icons.pie_chart_outline_rounded),
      selectedIcon: Icon(Icons.pie_chart_rounded),
      label: 'Analytics',
    ),
    NavigationDestination(
      icon: Icon(Icons.file_download_outlined),
      selectedIcon: Icon(Icons.file_download_rounded),
      label: 'Reports',
    ),
  ];

  Future<void> _openTransactionSheet({TransactionModel? existing}) async {
    final result = await TransactionFormSheet.show(
      context,
      categories: widget.controller.categories,
      existing: existing,
    );
    if (result == null || !mounted) return;

    switch (result) {
      case TransactionFormSaved(:final draft):
        if (draft.id == null) {
          await widget.controller.addTransaction(draft);
          _showSnackBar('Added "${draft.title}"');
        } else {
          await widget.controller.updateTransaction(draft);
          _showSnackBar('Updated "${draft.title}"');
        }
      case TransactionFormDeleted(:final transactionId):
        final target = existing;
        await widget.controller.deleteTransaction(transactionId);
        if (target != null) {
          _showUndoDeleteSnackBar(target);
        }
    }
  }

  Future<void> _handleDelete(TransactionModel tx) async {
    await widget.controller.deleteTransaction(tx.id);
    if (!mounted) return;
    _showUndoDeleteSnackBar(tx);
  }

  void _showUndoDeleteSnackBar(TransactionModel deleted) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text('Deleted "${deleted.title}"'),
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              widget.controller.restoreTransaction(deleted);
            },
          ),
        ),
      );
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  Future<void> _handleSeedDemoData() async {
    final count = await widget.controller.seedSampleData();
    if (!mounted) return;
    _showSnackBar('Loaded $count sample transactions');
  }

  Future<void> _handleClearAll() async {
    await widget.controller.clearAllTransactions();
    if (!mounted) return;
    _showSnackBar('All transactions cleared');
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 760;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final body = widget.controller.isLoading
            ? const Center(child: CircularProgressIndicator())
            : _buildActiveScreen();

        final fab = _selectedIndex <= 1
            ? FloatingActionButton.extended(
                key: const Key('add_transaction_fab'),
                onPressed: () => _openTransactionSheet(),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add Expense'),
              )
            : null;

        if (isWide) {
          return Scaffold(
            appBar: AppBar(title: Text(_titles[_selectedIndex])),
            floatingActionButton: fab,
            body: Row(
              children: [
                NavigationRail(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (i) =>
                      setState(() => _selectedIndex = i),
                  labelType: NavigationRailLabelType.all,
                  destinations: _destinations
                      .map(
                        (d) => NavigationRailDestination(
                          icon: d.icon,
                          selectedIcon: d.selectedIcon,
                          label: Text(d.label),
                        ),
                      )
                      .toList(),
                ),
                const VerticalDivider(width: 1),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 920),
                      child: body,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(title: Text(_titles[_selectedIndex])),
          body: body,
          floatingActionButton: fab,
          bottomNavigationBar: NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (i) => setState(() => _selectedIndex = i),
            destinations: _destinations,
          ),
        );
      },
    );
  }

  Widget _buildActiveScreen() {
    switch (_selectedIndex) {
      case 0:
        return DashboardScreen(
          controller: widget.controller,
          onAddTransaction: () => _openTransactionSheet(),
          onEditTransaction: (tx) => _openTransactionSheet(existing: tx),
          onDeleteTransaction: _handleDelete,
          onSeeAllTransactions: () => setState(() => _selectedIndex = 1),
          onOpenAnalytics: () => setState(() => _selectedIndex = 2),
          onSeedSampleData: _handleSeedDemoData,
        );
      case 1:
        return TransactionsScreen(
          controller: widget.controller,
          onAddTransaction: () => _openTransactionSheet(),
          onEditTransaction: (tx) => _openTransactionSheet(existing: tx),
          onDeleteTransaction: _handleDelete,
        );
      case 2:
        return AnalyticsScreen(controller: widget.controller);
      case 3:
      default:
        return ExportScreen(
          controller: widget.controller,
          exportCoordinator: widget.exportCoordinator,
          themeMode: widget.themeMode,
          onThemeModeChanged: widget.onThemeModeChanged,
          onSeedSampleData: _handleSeedDemoData,
          onClearAllData: _handleClearAll,
        );
    }
  }
}
