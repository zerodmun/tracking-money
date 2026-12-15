import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_strings.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/icon_registry.dart';
import '../../../data/models/category_model.dart';
import '../../../data/models/transaction_model.dart';
import '../../authentication/application/auth_controller.dart';
import '../../categories/application/category_controller.dart';
import '../../dashboard/application/dashboard_controller.dart';
import '../../reports/application/report_controller.dart';
import '../../synchronization/application/sync_controller.dart';
import '../application/transaction_controller.dart';

class TransactionFormPage extends StatefulWidget {
  final TransactionModel? existing;

  const TransactionFormPage({super.key, this.existing});

  @override
  State<TransactionFormPage> createState() => _TransactionFormPageState();
}

class _TransactionFormPageState extends State<TransactionFormPage> {
  final _formKey = GlobalKey<FormState>();
  late TransactionType _type;
  late TextEditingController _amountController;
  late TextEditingController _titleController;
  late TextEditingController _notesController;
  late DateTime _selectedDate;
  String? _selectedCategoryId;
  String? _selectedPaymentMethod;
  bool _isSaving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final tx = widget.existing;
    _type = tx?.type ?? TransactionType.expense;
    _amountController = TextEditingController(
      text: tx != null ? CurrencyFormatter.formatNumberInput(tx.amount) : '',
    );
    _titleController = TextEditingController(text: tx?.title ?? '');
    _notesController = TextEditingController(text: tx?.notes ?? '');
    _selectedDate = tx?.date ?? DateTime.now();
    _selectedCategoryId = tx?.categoryId;
    _selectedPaymentMethod = tx?.paymentMethod;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final cs = Theme.of(context).colorScheme;
    final appColors = context.appColors;
    final catCtrl = context.watch<CategoryController>();
    final availableCategories = _type == TransactionType.expense
        ? catCtrl.expenseCategories
        : catCtrl.incomeCategories;

    if (_selectedCategoryId == null ||
        !availableCategories.any((c) => c.id == _selectedCategoryId)) {
      if (availableCategories.isNotEmpty) {
        _selectedCategoryId = availableCategories.first.id;
      }
    }

    final activeTypeColor = _type == TransactionType.income
        ? appColors.income
        : appColors.expense;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? s.editTransaction : s.addTransaction),
        actions: [
          if (_isEditing)
            IconButton(
              tooltip: s.deleteTransactionTooltip,
              icon: Icon(Icons.delete_outline_rounded, color: cs.error),
              onPressed: _isSaving ? null : _confirmDelete,
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            // Transaction Type Selector (distinct colors: Red for Expense, Green for Income)
            SegmentedButton<TransactionType>(
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(
                selectedBackgroundColor: activeTypeColor,
                selectedForegroundColor: Colors.white,
              ),
              segments: [
                ButtonSegment(
                  value: TransactionType.expense,
                  label: Text(s.expense),
                  icon: const Icon(Icons.arrow_upward_rounded),
                ),
                ButtonSegment(
                  value: TransactionType.income,
                  label: Text(s.income),
                  icon: const Icon(Icons.arrow_downward_rounded),
                ),
              ],
              selected: {_type},
              onSelectionChanged: (selection) {
                setState(() {
                  _type = selection.first;
                  _selectedCategoryId = null;
                });
              },
            ),
            const SizedBox(height: 18),

            // Amount Input (Integer Rupiah)
            TextFormField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                _IdrThousandInputFormatter(),
              ],
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: _type == TransactionType.income
                        ? appColors.income
                        : appColors.expense,
                  ),
              decoration: InputDecoration(
                labelText: s.amountIdrLabel,
                prefixText: 'Rp ',
                hintText: '0',
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return s.amountRequired;
                }
                final parsed = CurrencyFormatter.parseIdrString(value);
                if (parsed == null || parsed <= 0) {
                  return s.amountMustBePositive;
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Description / Title
            TextFormField(
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: s.descriptionLabel,
                hintText: s.descriptionHint,
                prefixIcon: const Icon(Icons.edit_note_rounded),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return s.descriptionRequired;
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Date Picker
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: _pickDate,
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: s.transactionDateLabel,
                  prefixIcon: const Icon(Icons.calendar_today_rounded),
                  suffixIcon: const Icon(Icons.chevron_right_rounded),
                ),
                child: Text(
                  AppDateUtils.formatFull(_selectedDate, locale: s.localeTag),
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
            ),
            const SizedBox(height: 18),

            // Category Selection
            Text(
              s.category,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 10),
            if (availableCategories.isEmpty)
              Text(
                s.noCategoryForType,
                style: TextStyle(color: cs.error),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: availableCategories
                    .map((cat) => _buildCategoryChip(cat, activeTypeColor, s))
                    .toList(),
              ),
            const SizedBox(height: 18),

            // Payment Method (Optional)
            Text(
              s.paymentMethodOptional,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: AppConstants.paymentMethods.map((method) {
                final selected = _selectedPaymentMethod == method;
                return ChoiceChip(
                  showCheckmark: false,
                  label: Text(s.localizePaymentMethod(method)),
                  selected: selected,
                  onSelected: (v) {
                    setState(() {
                      _selectedPaymentMethod = v ? method : null;
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // Notes (Optional)
            TextFormField(
              controller: _notesController,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: s.notesOptional,
                hintText: s.notesHint,
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 24),

            // Submit Button
            FilledButton.icon(
              onPressed: _isSaving ? null : _submit,
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_rounded),
              label: Text(
                _isEditing ? s.saveChanges : s.saveTransaction,
              ),
              style: FilledButton.styleFrom(
                backgroundColor: activeTypeColor,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryChip(
    CategoryModel cat,
    Color activeTypeColor,
    AppStrings s,
  ) {
    final isSelected = _selectedCategoryId == cat.id;
    final catColor = Color(cat.colorValue);
    return FilterChip(
      showCheckmark: false,
      selected: isSelected,
      selectedColor: activeTypeColor,
      avatar: Icon(
        IconRegistry.resolve(cat.iconKey),
        size: 18,
        color: isSelected ? Colors.white : catColor,
      ),
      label: Text(
        s.localizeCategoryName(cat),
        style: TextStyle(
          color: isSelected
              ? Colors.white
              : Theme.of(context).colorScheme.onSurface,
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
        ),
      ),
      onSelected: (_) => setState(() => _selectedCategoryId = cat.id),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      locale: Localizations.localeOf(context),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _submit() async {
    final s = AppStrings.of(context);
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.selectCategoryFirst)),
      );
      return;
    }

    final amount = CurrencyFormatter.parseIdrString(_amountController.text)!;
    setState(() => _isSaving = true);

    try {
      final txCtrl = context.read<TransactionController>();
      final authCtrl = context.read<AuthController>();
      final dashCtrl = context.read<DashboardController>();
      final reportCtrl = context.read<ReportController>();
      final syncCtrl = context.read<SyncController>();

      if (_isEditing) {
        await txCtrl.editTransaction(
          existing: widget.existing!,
          title: _titleController.text,
          amount: amount,
          type: _type,
          categoryId: _selectedCategoryId!,
          date: _selectedDate,
          paymentMethod: _selectedPaymentMethod,
          notes: _notesController.text,
        );
      } else {
        await txCtrl.addTransaction(
          title: _titleController.text,
          amount: amount,
          type: _type,
          categoryId: _selectedCategoryId!,
          date: _selectedDate,
          paymentMethod: _selectedPaymentMethod,
          notes: _notesController.text,
          userId: authCtrl.uid,
        );
      }

      await Future.wait([
        dashCtrl.refresh(),
        reportCtrl.loadReport(),
        syncCtrl.refreshStatus(),
      ]);

      if (authCtrl.isSignedIn &&
          authCtrl.firebaseAvailable &&
          authCtrl.uid != null) {
        syncCtrl.syncNow(uid: authCtrl.uid!);
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.failedToSave(e))),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _confirmDelete() async {
    final s = AppStrings.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.deleteTransactionTitle),
        content: Text(s.deleteTransactionSyncConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isSaving = true);
    try {
      await context
          .read<TransactionController>()
          .deleteTransaction(widget.existing!.id);
      if (!mounted) return;
      await Future.wait([
        context.read<DashboardController>().refresh(),
        context.read<ReportController>().loadReport(),
        context.read<SyncController>().refreshStatus(),
      ]);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}

class _IdrThousandInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return const TextEditingValue(text: '');
    }
    final parsed = int.tryParse(digits);
    if (parsed == null) return oldValue;
    final formatted = CurrencyFormatter.formatNumberInput(parsed);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
