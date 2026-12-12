import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/icon_registry.dart';
import '../../../data/models/transaction_model.dart';
import '../../../data/repositories/transaction_repository.dart';
import '../../../shared/widgets/empty_state_widget.dart';
import '../../categories/application/category_controller.dart';
import '../../dashboard/application/dashboard_controller.dart';
import '../../reports/application/report_controller.dart';
import '../application/transaction_controller.dart';
import 'transaction_form_page.dart';

class TransactionsPage extends StatefulWidget {
  const TransactionsPage({super.key});

  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      context.read<TransactionController>().loadMore();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final txCtrl = context.watch<TransactionController>();
    final catCtrl = context.watch<CategoryController>();
    final appColors = context.appColors;
    final cs = Theme.of(context).colorScheme;
    final filter = txCtrl.filter;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Transaksi'),
        actions: [
          IconButton(
            tooltip: 'Filter & Urutkan',
            icon: Badge(
              isLabelVisible: filter.hasActiveFilters,
              child: const Icon(Icons.tune_rounded),
            ),
            onPressed: () => _openFilterSheet(context),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar & Quick Type Chips
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Cari deskripsi atau catatan...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () {
                              _searchController.clear();
                              txCtrl.updateFilter(
                                filter.copyWith(clearSearch: true),
                              );
                            },
                          )
                        : null,
                  ),
                  onSubmitted: (val) {
                    txCtrl.updateFilter(filter.copyWith(search: val));
                  },
                  onChanged: (val) {
                    setState(() {});
                    if (val.isEmpty) {
                      txCtrl.updateFilter(filter.copyWith(clearSearch: true));
                    }
                  },
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: const Text('Semua'),
                        selected: filter.type == null,
                        onSelected: (_) => txCtrl.updateFilter(
                          filter.copyWith(clearType: true),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Pemasukan'),
                        selected: filter.type == TransactionType.income,
                        onSelected: (_) => txCtrl.updateFilter(
                          filter.copyWith(type: TransactionType.income),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Pengeluaran'),
                        selected: filter.type == TransactionType.expense,
                        onSelected: (_) => txCtrl.updateFilter(
                          filter.copyWith(type: TransactionType.expense),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Paginated Transaction List
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => txCtrl.loadInitial(),
              child: txCtrl.isLoading && txCtrl.items.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : txCtrl.items.isEmpty
                      ? EmptyStateWidget(
                          icon: Icons.receipt_long_rounded,
                          title: filter.hasActiveFilters
                              ? 'Tidak ada transaksi yang cocok'
                              : 'Belum ada riwayat transaksi',
                          subtitle: filter.hasActiveFilters
                              ? 'Ubah kata kunci pencarian atau filter untuk melihat transaksi lainnya.'
                              : 'Tap tombol + untuk mulai mencatat keuanganmu secara offline.',
                          actionLabel: filter.hasActiveFilters
                              ? 'Reset Filter'
                              : 'Tambah Transaksi',
                          onAction: () {
                            if (filter.hasActiveFilters) {
                              _searchController.clear();
                              txCtrl.clearFilters();
                            } else {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const TransactionFormPage(),
                                ),
                              );
                            }
                          },
                        )
                      : ListView.separated(
                          controller: _scrollController,
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
                          itemCount:
                              txCtrl.items.length + (txCtrl.hasMore ? 1 : 0),
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            if (index >= txCtrl.items.length) {
                              return const Padding(
                                padding: EdgeInsets.all(16),
                                child: Center(
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                              );
                            }
                            final tx = txCtrl.items[index];
                            final cat = catCtrl.byId[tx.categoryId];
                            final catColor = Color(cat?.colorValue ?? 0xFF607D8B);

                            return Dismissible(
                              key: ValueKey(tx.id),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 20),
                                decoration: BoxDecoration(
                                  color: cs.errorContainer,
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Icon(
                                  Icons.delete_outline_rounded,
                                  color: cs.onErrorContainer,
                                ),
                              ),
                              confirmDismiss: (_) => _confirmDeleteDialog(context),
                              onDismissed: (_) async {
                                await txCtrl.deleteTransaction(tx.id);
                                if (!context.mounted) return;
                                await Future.wait([
                                  context.read<DashboardController>().refresh(),
                                  context.read<ReportController>().loadReport(),
                                ]);
                              },
                              child: Card(
                                child: ListTile(
                                  onTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            TransactionFormPage(existing: tx),
                                      ),
                                    );
                                  },
                                  leading: Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color: catColor.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      IconRegistry.resolve(
                                        cat?.iconKey ?? 'category',
                                      ),
                                      color: catColor,
                                      size: 21,
                                    ),
                                  ),
                                  title: Text(
                                    tx.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                  subtitle: Text(
                                    '${cat?.name ?? 'Other'} • ${AppDateUtils.formatFull(tx.date)}'
                                    '${tx.paymentMethod != null ? ' • ${tx.paymentMethod}' : ''}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                  trailing: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        CurrencyFormatter.formatIdr(
                                          tx.isIncome ? tx.amount : -tx.amount,
                                          showSign: true,
                                        ),
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                              color: tx.isIncome
                                                  ? appColors.income
                                                  : appColors.expense,
                                            ),
                                      ),
                                      if (tx.syncStatus == SyncStatus.pending)
                                        Icon(
                                          Icons.cloud_upload_outlined,
                                          size: 13,
                                          color: cs.onSurfaceVariant,
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ),
        ],
      ),
    );
  }

  Future<bool?> _confirmDeleteDialog(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Transaksi?'),
        content: const Text('Transaksi ini akan dihapus dari riwayat.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  Future<void> _openFilterSheet(BuildContext context) async {
    final txCtrl = context.read<TransactionController>();
    final catCtrl = context.read<CategoryController>();
    var working = txCtrl.filter;

    await showModalBottomSheet<void>(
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
                    'Filter & Urutan',
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),

                  // Sort by
                  Text('Urutkan', style: Theme.of(ctx).textTheme.titleSmall),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Tanggal Terbaru'),
                        selected: working.sortBy == TransactionSortBy.dateDesc,
                        onSelected: (_) => setModalState(
                          () => working = working.copyWith(
                            sortBy: TransactionSortBy.dateDesc,
                          ),
                        ),
                      ),
                      ChoiceChip(
                        label: const Text('Tanggal Terlama'),
                        selected: working.sortBy == TransactionSortBy.dateAsc,
                        onSelected: (_) => setModalState(
                          () => working = working.copyWith(
                            sortBy: TransactionSortBy.dateAsc,
                          ),
                        ),
                      ),
                      ChoiceChip(
                        label: const Text('Nominal Terbesar'),
                        selected: working.sortBy == TransactionSortBy.amountDesc,
                        onSelected: (_) => setModalState(
                          () => working = working.copyWith(
                            sortBy: TransactionSortBy.amountDesc,
                          ),
                        ),
                      ),
                      ChoiceChip(
                        label: const Text('Nominal Terkecil'),
                        selected: working.sortBy == TransactionSortBy.amountAsc,
                        onSelected: (_) => setModalState(
                          () => working = working.copyWith(
                            sortBy: TransactionSortBy.amountAsc,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Date Range
                  Text(
                    'Rentang Tanggal',
                    style: Theme.of(ctx).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.date_range_rounded, size: 18),
                          label: Text(
                            working.startDate != null
                                ? AppDateUtils.formatShort(working.startDate!)
                                : 'Dari Tanggal',
                          ),
                          onPressed: () async {
                            final d = await showDatePicker(
                              context: ctx,
                              initialDate: working.startDate ?? DateTime.now(),
                              firstDate: DateTime(2000),
                              lastDate: DateTime(2100),
                            );
                            if (d != null) {
                              setModalState(
                                () => working = working.copyWith(
                                  startDate: AppDateUtils.startOfDay(d),
                                ),
                              );
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.date_range_rounded, size: 18),
                          label: Text(
                            working.endDate != null
                                ? AppDateUtils.formatShort(working.endDate!)
                                : 'Sampai Tanggal',
                          ),
                          onPressed: () async {
                            final d = await showDatePicker(
                              context: ctx,
                              initialDate: working.endDate ?? DateTime.now(),
                              firstDate: DateTime(2000),
                              lastDate: DateTime(2100),
                            );
                            if (d != null) {
                              setModalState(
                                () => working = working.copyWith(
                                  endDate: AppDateUtils.endOfDay(d),
                                ),
                              );
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Category filter
                  Text('Kategori', style: Theme.of(ctx).textTheme.titleSmall),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String?>(
                    initialValue: working.categoryId,
                    decoration: const InputDecoration(
                      hintText: 'Semua Kategori',
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Semua Kategori'),
                      ),
                      ...catCtrl.categories.map(
                        (c) => DropdownMenuItem<String?>(
                          value: c.id,
                          child: Text(
                            '${c.name} (${c.type == TransactionType.income ? 'Masuk' : 'Keluar'})',
                          ),
                        ),
                      ),
                    ],
                    onChanged: (v) {
                      setModalState(() {
                        working = v == null
                            ? working.copyWith(clearCategoryId: true)
                            : working.copyWith(categoryId: v);
                      });
                    },
                  ),
                  const SizedBox(height: 20),

                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            txCtrl.clearFilters();
                            Navigator.of(ctx).pop();
                          },
                          child: const Text('Reset'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: () {
                            txCtrl.updateFilter(working);
                            Navigator.of(ctx).pop();
                          },
                          child: const Text('Terapkan'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
