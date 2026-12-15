import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/utils/app_strings.dart';
import '../../../core/utils/icon_registry.dart';
import '../../../data/models/category_model.dart';
import '../../../data/models/transaction_model.dart';
import '../../authentication/application/auth_controller.dart';
import '../../dashboard/application/dashboard_controller.dart';
import '../../reports/application/report_controller.dart';
import '../../transactions/application/transaction_controller.dart';
import '../application/category_controller.dart';

class CategoriesPage extends StatefulWidget {
  const CategoriesPage({super.key});

  @override
  State<CategoriesPage> createState() => _CategoriesPageState();
}

class _CategoriesPageState extends State<CategoriesPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final catCtrl = context.watch<CategoryController>();

    return Scaffold(
      appBar: AppBar(
        title: Text(s.navCategories),
        actions: [
          IconButton(
            tooltip: s.addCategoryTooltip,
            icon: const Icon(Icons.add_rounded),
            onPressed: () {
              final type = _tabController.index == 0
                  ? TransactionType.expense
                  : TransactionType.income;
              _openCategoryEditor(context, initialType: type);
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: '${s.expense} (${catCtrl.expenseCategories.length})'),
            Tab(text: '${s.income} (${catCtrl.incomeCategories.length})'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildCategoryList(context, catCtrl.expenseCategories, s),
          _buildCategoryList(context, catCtrl.incomeCategories, s),
        ],
      ),
    );
  }

  Widget _buildCategoryList(
    BuildContext context,
    List<CategoryModel> categories,
    AppStrings s,
  ) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
      itemCount: categories.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final cat = categories[index];
        final catColor = Color(cat.colorValue);
        return Card(
          child: ListTile(
            leading: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: catColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                IconRegistry.resolve(cat.iconKey),
                color: catColor,
                size: 21,
              ),
            ),
            title: Text(
              s.localizeCategoryName(cat),
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              cat.isDefault ? s.defaultCategorySub : s.customCategorySub,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: s.edit,
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  onPressed: () => _openCategoryEditor(
                    context,
                    existing: cat,
                    initialType: cat.type,
                  ),
                ),
                IconButton(
                  tooltip: s.delete,
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  onPressed: () => _handleDelete(context, cat),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openCategoryEditor(
    BuildContext context, {
    CategoryModel? existing,
    required TransactionType initialType,
  }) async {
    final s = AppStrings.of(context);
    final nameCtrl = TextEditingController(
      text: existing != null ? s.localizeCategoryName(existing) : '',
    );
    var selectedType = existing?.type ?? initialType;
    var selectedIcon = existing?.iconKey ?? 'category';
    var selectedColor = existing?.colorValue ?? IconRegistry.colorPalette.first;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          return Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              4,
              16,
              MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    existing != null ? s.editCategory : s.newCategory,
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 14),
                  if (existing == null) ...[
                    SegmentedButton<TransactionType>(
                      segments: [
                        ButtonSegment(
                          value: TransactionType.expense,
                          label: Text(s.expense),
                        ),
                        ButtonSegment(
                          value: TransactionType.income,
                          label: Text(s.income),
                        ),
                      ],
                      selected: {selectedType},
                      onSelectionChanged: (sel) =>
                          setModalState(() => selectedType = sel.first),
                    ),
                    const SizedBox(height: 14),
                  ],
                  TextField(
                    controller: nameCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      labelText: s.categoryNameLabel,
                      hintText: s.categoryNameHint,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(s.pickColor, style: Theme.of(ctx).textTheme.titleSmall),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: IconRegistry.colorPalette.map((colorVal) {
                      final isSelected = selectedColor == colorVal;
                      return GestureDetector(
                        onTap: () =>
                            setModalState(() => selectedColor = colorVal),
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: Color(colorVal),
                            shape: BoxShape.circle,
                            border: isSelected
                                ? Border.all(
                                    color: Theme.of(ctx).colorScheme.onSurface,
                                    width: 2.5,
                                  )
                                : null,
                          ),
                          child: isSelected
                              ? const Icon(
                                  Icons.check,
                                  color: Colors.white,
                                  size: 18,
                                )
                              : null,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  Text(s.pickIcon, style: Theme.of(ctx).textTheme.titleSmall),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: IconRegistry.icons.entries.map((entry) {
                      final isSelected = selectedIcon == entry.key;
                      return InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () =>
                            setModalState(() => selectedIcon = entry.key),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? Color(selectedColor).withValues(alpha: 0.2)
                                : Theme.of(ctx)
                                    .colorScheme
                                    .surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(12),
                            border: isSelected
                                ? Border.all(
                                    color: Color(selectedColor),
                                    width: 1.8,
                                  )
                                : null,
                          ),
                          child: Icon(
                            entry.value,
                            size: 22,
                            color: isSelected
                                ? Color(selectedColor)
                                : Theme.of(ctx).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: () async {
                      if (nameCtrl.text.trim().isEmpty) return;
                      await context.read<CategoryController>().saveCategory(
                            existing: existing,
                            name: nameCtrl.text,
                            type: selectedType,
                            iconKey: selectedIcon,
                            colorValue: selectedColor,
                            userId: context.read<AuthController>().uid,
                          );
                      if (ctx.mounted) Navigator.of(ctx).pop(true);
                    },
                    child: Text(s.saveCategory),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    nameCtrl.dispose();

    if (saved == true && context.mounted) {
      await Future.wait([
        context.read<DashboardController>().refresh(),
        context.read<ReportController>().loadReport(),
      ]);
    }
  }

  Future<void> _handleDelete(BuildContext context, CategoryModel cat) async {
    final s = AppStrings.of(context);
    final catCtrl = context.read<CategoryController>();
    final sameTypeOthers = catCtrl.categories
        .where((c) => c.type == cat.type && c.id != cat.id)
        .toList();

    if (sameTypeOthers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.mustKeepOneCategory),
        ),
      );
      return;
    }

    final refCount = await catCtrl.countTransactionsUsing(cat.id);
    if (!context.mounted) return;

    String? replacementId = sameTypeOthers.first.id;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(s.deleteCategoryTitle(s.localizeCategoryName(cat))),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (refCount > 0) ...[
                Text(s.categoryInUseWarning(refCount)),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: replacementId,
                  decoration: InputDecoration(
                    labelText: s.moveToCategory,
                  ),
                  items: sameTypeOthers
                      .map((c) => DropdownMenuItem(
                            value: c.id,
                            child: Text(s.localizeCategoryName(c)),
                          ))
                      .toList(),
                  onChanged: (v) => setDialogState(() => replacementId = v),
                ),
              ] else
                Text(s.categoryUnused),
            ],
          ),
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
      ),
    );

    if (confirmed != true || !context.mounted) return;
    await catCtrl.deleteCategory(
      cat.id,
      reassignToCategoryId: refCount > 0 ? replacementId : null,
    );
    if (!context.mounted) return;
    await Future.wait([
      context.read<TransactionController>().loadInitial(),
      context.read<DashboardController>().refresh(),
      context.read<ReportController>().loadReport(),
    ]);
  }
}
