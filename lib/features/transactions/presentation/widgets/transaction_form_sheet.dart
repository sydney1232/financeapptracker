import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/category_palette.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_range_utils.dart';
import '../../domain/models/category_model.dart';
import '../../domain/models/transaction_model.dart';

/// Result returned by [TransactionFormSheet] when the user saves or deletes.
sealed class TransactionFormResult {
  const TransactionFormResult();
}

class TransactionFormSaved extends TransactionFormResult {
  const TransactionFormSaved(this.draft);
  final TransactionDraft draft;
}

class TransactionFormDeleted extends TransactionFormResult {
  const TransactionFormDeleted(this.transactionId);
  final int transactionId;
}

/// Modal bottom sheet for creating or editing a financial transaction.
class TransactionFormSheet extends StatefulWidget {
  const TransactionFormSheet({
    super.key,
    required this.categories,
    this.existing,
    this.initialType = TransactionType.expense,
  });

  final List<CategoryModel> categories;
  final TransactionModel? existing;
  final TransactionType initialType;

  static Future<TransactionFormResult?> show(
    BuildContext context, {
    required List<CategoryModel> categories,
    TransactionModel? existing,
    TransactionType initialType = TransactionType.expense,
  }) {
    return showModalBottomSheet<TransactionFormResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => TransactionFormSheet(
        categories: categories,
        existing: existing,
        initialType: initialType,
      ),
    );
  }

  @override
  State<TransactionFormSheet> createState() => _TransactionFormSheetState();
}

class _TransactionFormSheetState extends State<TransactionFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late final TextEditingController _notesController;

  late TransactionType _type;
  late int _selectedCategoryId;
  late DateTime _occurredAt;
  late PaymentMethod _paymentMethod;

  bool get _isEditing => widget.existing != null;

  List<CategoryModel> get _availableCategories {
    final wantIncome = _type == TransactionType.income;
    final filtered = widget.categories
        .where((c) => c.isIncome == wantIncome)
        .toList();
    return filtered.isNotEmpty ? filtered : widget.categories;
  }

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _type = existing?.type ?? widget.initialType;
    _occurredAt = existing?.occurredAt ?? DateTime.now();
    _paymentMethod = existing?.paymentMethod ?? PaymentMethod.card;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _amountController = TextEditingController(
      text: existing != null
          ? CurrencyFormatter.toPlainDecimal(existing.amountCents)
          : '',
    );
    _notesController = TextEditingController(text: existing?.notes ?? '');

    final available = _availableCategories;
    _selectedCategoryId = existing?.category.id ??
        (available.isNotEmpty ? available.first.id : 1);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _onTypeChanged(TransactionType next) {
    if (_type == next) return;
    setState(() {
      _type = next;
      final available = _availableCategories;
      if (available.isNotEmpty &&
          !available.any((c) => c.id == _selectedCategoryId)) {
        _selectedCategoryId = available.first.id;
      }
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _occurredAt,
      firstDate: DateTime(2015, 1, 1),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _occurredAt = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _occurredAt.hour,
          _occurredAt.minute,
        );
      });
    }
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final cents = CurrencyFormatter.parseToCents(_amountController.text);
    if (cents == null || cents <= 0) return;

    final draft = TransactionDraft(
      id: widget.existing?.id,
      title: _titleController.text.trim(),
      amountCents: cents,
      type: _type,
      categoryId: _selectedCategoryId,
      occurredAt: _occurredAt,
      paymentMethod: _paymentMethod,
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
    );

    Navigator.of(context).pop(TransactionFormSaved(draft));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final availableCategories = _availableCategories;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, bottomInset + 24),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _isEditing ? 'Edit Transaction' : 'New Transaction',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (_isEditing)
                    IconButton(
                      tooltip: 'Delete transaction',
                      onPressed: () {
                        Navigator.of(context).pop(
                          TransactionFormDeleted(widget.existing!.id),
                        );
                      },
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: scheme.error,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),

              // Expense vs Income segmented toggle
              SegmentedButton<TransactionType>(
                segments: const [
                  ButtonSegment(
                    value: TransactionType.expense,
                    label: Text('Expense'),
                    icon: Icon(Icons.arrow_upward_rounded, size: 18),
                  ),
                  ButtonSegment(
                    value: TransactionType.income,
                    label: Text('Income'),
                    icon: Icon(Icons.arrow_downward_rounded, size: 18),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (set) => _onTypeChanged(set.first),
              ),
              const SizedBox(height: 16),

              // Amount input
              TextFormField(
                key: const Key('tx_amount_field'),
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                ],
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                decoration: const InputDecoration(
                  labelText: 'Amount',
                  prefixText: r'$ ',
                  hintText: '0.00',
                ),
                validator: (value) {
                  final cents = CurrencyFormatter.parseToCents(value ?? '');
                  if (cents == null || cents <= 0) {
                    return 'Enter an amount greater than \$0.00';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),

              // Title input
              TextFormField(
                key: const Key('tx_title_field'),
                controller: _titleController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'e.g., Weekly Groceries, Rent, Coffee',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a short description';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Category selector
              Text(
                'Category',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: availableCategories.map((category) {
                  final selected = category.id == _selectedCategoryId;
                  final catColor = CategoryPalette.colorFromHex(
                    category.colorHex,
                  );
                  return ChoiceChip(
                    selected: selected,
                    showCheckmark: false,
                    avatar: Icon(
                      CategoryPalette.iconFor(category.iconKey),
                      size: 16,
                      color: selected ? scheme.onPrimaryContainer : catColor,
                    ),
                    label: Text(category.name),
                    onSelected: (_) =>
                        setState(() => _selectedCategoryId = category.id),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // Date & Payment method row
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: _pickDate,
                      borderRadius: BorderRadius.circular(14),
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Date',
                          suffixIcon: Icon(
                            Icons.calendar_today_rounded,
                            size: 18,
                          ),
                        ),
                        child: Text(
                          DateRangeUtils.shortDate.format(_occurredAt),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<PaymentMethod>(
                      initialValue: _paymentMethod,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Method'),
                      items: PaymentMethod.values
                          .map(
                            (m) => DropdownMenuItem(
                              value: m,
                              child: Text(
                                m.label,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _paymentMethod = value);
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Notes field
              TextFormField(
                key: const Key('tx_notes_field'),
                controller: _notesController,
                maxLines: 2,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                  hintText: 'Merchant details, receipt ref, or split info',
                ),
              ),
              const SizedBox(height: 20),

              FilledButton.icon(
                key: const Key('tx_save_button'),
                onPressed: _submit,
                icon: Icon(
                  _isEditing ? Icons.check_rounded : Icons.add_rounded,
                ),
                label: Text(
                  _isEditing ? 'Save Changes' : 'Add ${_type.label}',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
