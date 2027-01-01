import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'core/database/app_database.dart';
import 'features/export/services/export_coordinator.dart';
import 'features/transactions/data/drift_finance_repository.dart';
import 'features/transactions/presentation/controllers/finance_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final database = AppDatabase();
  final repository = DriftFinanceRepository(database);
  final controller = FinanceController(repository);
  final exportCoordinator = ExportCoordinator();

  runApp(
    FinanceTrackerApp(
      controller: controller,
      exportCoordinator: exportCoordinator,
    ),
  );
}
