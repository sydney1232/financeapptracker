import 'package:material_ui/material_ui.dart';

import '../features/export/services/export_coordinator.dart';
import '../features/transactions/presentation/controllers/finance_controller.dart';
import 'navigation/app_shell.dart';
import 'theme/app_theme.dart';

/// Root Flutter application widget with dependency-injected services
/// for clean separation and full widget testability.
class FinanceTrackerApp extends StatefulWidget {
  const FinanceTrackerApp({
    super.key,
    required this.controller,
    required this.exportCoordinator,
    this.initialThemeMode = ThemeMode.system,
  });

  final FinanceController controller;
  final ExportCoordinator exportCoordinator;
  final ThemeMode initialThemeMode;

  @override
  State<FinanceTrackerApp> createState() => _FinanceTrackerAppState();
}

class _FinanceTrackerAppState extends State<FinanceTrackerApp> {
  late ThemeMode _themeMode = widget.initialThemeMode;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'LedgerFlow Finance Tracker',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: _themeMode,
      home: AppShell(
        controller: widget.controller,
        exportCoordinator: widget.exportCoordinator,
        themeMode: _themeMode,
        onThemeModeChanged: (mode) => setState(() => _themeMode = mode),
      ),
    );
  }
}
