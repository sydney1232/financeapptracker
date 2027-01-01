# LedgerFlow — Personal Finance & Expense Tracker
<img width="220" height="505" alt="image" src="https://github.com/user-attachments/assets/957de38c-3456-4582-b616-f74f65cdb634" />
<img width="220" height="505" alt="image" src="https://github.com/user-attachments/assets/150b2f0e-7dd3-4b1e-a913-525a354b5060" />
<img width="220" height="505" alt="image" src="https://github.com/user-attachments/assets/22c7a661-a1ea-474a-b9bb-138f80f6938d" />
<img width="220" height="505" alt="image" src="https://github.com/user-attachments/assets/661c456b-2d2f-4759-ae62-36de15ebc9d3" />



A clean-architecture Flutter portfolio application for tracking expenses and income, visualizing spending patterns with interactive charts, and exporting structured financial reports to PDF and CSV.

## Highlights & Tech Stack

- **Local Persistence — Drift (SQLite)**: Relational schema (`Categories` and `Transactions` tables with foreign keys), dedicated DAOs (`CategoriesDao`, `TransactionsDao`), reactive `watch*` streams, integer-cent monetary storage (`amountCents`) to prevent floating-point rounding drift, and seeded starter categories.
- **Interactive Analytics — `fl_chart`**:
  - **Category Spending Donut Chart** (`PieChart`): tap slices or legend chips to highlight categories and inspect exact spend and share percentage.
  - **Daily Spending Trend** (`LineChart`): smooth curved area chart with touch-scrubbing tooltips.
  - **6-Month Cash Flow Comparison** (`BarChart`): grouped income vs. expense bars with interactive tooltips.
  - **Monthly Category Budgets**: inline customizable monthly limits with color-coded progress indicators.
- **Reports & Export — PDF & CSV**:
  - **PDF Financial Statements** (`pdf`): multi-page A4 reports with executive KPI summary, category breakdown table, itemized ledger, and pagination footers.
  - **CSV Spreadsheets** (`csv`): RFC-4180 compliant UTF-8 exports ready for Excel or Google Sheets.
  - **Native Sharing** (`share_plus` + `path_provider`): exports are persisted locally and shareable via the platform share sheet.

## Project Structure

```text
lib/
├── main.dart                         # Dependency bootstrap
├── app/
│   ├── app.dart                      # Root MaterialApp & theme mode state
│   ├── navigation/app_shell.dart     # Responsive NavigationBar / NavigationRail
│   └── theme/                        # Material 3 light/dark themes & category palette
├── core/
│   ├── database/                     # Drift AppDatabase, Tables, and DAOs
│   ├── utils/                        # Integer-cent currency formatter & date windows
│   └── widgets/                      # Reusable KPI card & empty state components
└── features/
    ├── transactions/                 # Domain models, Repository contract, Drift impl, Controller, Dashboard & Ledger UI
    ├── analytics/                    # Pure AnalyticsSummary engine & interactive fl_chart widgets
    └── export/                       # CsvExportService, PdfExportService, ExportCoordinator & Reports screen
```

## Architecture & Documentation

- **Architectural Design**: Detailed layer architecture, Drift SQLite schema, reactive data flow, analytics engine, and export pipeline are documented in [docs/architecture/ledgerflow-architecture.txt](docs/architecture/ledgerflow-architecture.txt).
- **Automated Tests (`test/`)**: Covers integer-cent currency formatting (`test/core/currency_formatter_test.dart`), in-memory Drift repository CRUD (`test/core/database/drift_repository_test.dart`), RFC-4180 CSV & multi-page PDF exports (`test/features/export/export_services_test.dart`), and end-to-end widget navigation (`test/widget_test.dart`).

## Development Commands

```bash
# Install dependencies
flutter pub get

# Regenerate Drift database code after schema/DAO changes
dart run build_runner build

# Static analysis
dart analyze

# Run unit, Drift database, and widget tests
flutter test
```
