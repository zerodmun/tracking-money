import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_strings.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/icon_registry.dart';
import '../../../data/models/transaction_model.dart';
import '../../../domain/entities/financial_report.dart';
import '../../../shared/widgets/empty_state_widget.dart';
import '../../../shared/widgets/lightweight_charts.dart';
import '../../categories/application/category_controller.dart';
import '../../transactions/presentation/transaction_form_page.dart';
import '../application/report_controller.dart';

class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final reportCtrl = context.watch<ReportController>();
    final catCtrl = context.watch<CategoryController>();
    final summary = reportCtrl.summary;
    final appColors = context.appColors;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(s.financialReportsTitle),
        actions: [
          PopupMenuButton<String>(
            tooltip: s.exportReportTooltip,
            icon: const Icon(Icons.download_rounded),
            onSelected: (value) => _handleExport(context, value),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'xlsx_save',
                child: ListTile(
                  dense: true,
                  leading: const Icon(Icons.table_chart_rounded),
                  title: Text(s.saveReportXlsx),
                ),
              ),
              PopupMenuItem(
                value: 'csv_save',
                child: ListTile(
                  dense: true,
                  leading: const Icon(Icons.description_rounded),
                  title: Text(s.saveReportCsv),
                ),
              ),
              PopupMenuItem(
                value: 'xlsx_share',
                child: ListTile(
                  dense: true,
                  leading: const Icon(Icons.share_rounded),
                  title: Text(s.shareReportXlsx),
                ),
              ),
              PopupMenuItem(
                value: 'csv_share',
                child: ListTile(
                  dense: true,
                  leading: const Icon(Icons.share_outlined),
                  title: Text(s.shareReportCsv),
                ),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'all_xlsx_save',
                child: ListTile(
                  dense: true,
                  leading: const Icon(Icons.archive_rounded),
                  title: Text(s.exportAllXlsx),
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Period Type Selector
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Row(
              children: [
                _periodChip(reportCtrl, ReportPeriodType.daily, s.periodDaily),
                const SizedBox(width: 8),
                _periodChip(
                  reportCtrl,
                  ReportPeriodType.weekly,
                  s.periodWeekly,
                ),
                const SizedBox(width: 8),
                _periodChip(
                  reportCtrl,
                  ReportPeriodType.monthly,
                  s.periodMonthly,
                ),
                const SizedBox(width: 8),
                _periodChip(
                  reportCtrl,
                  ReportPeriodType.yearly,
                  s.periodYearly,
                ),
                const SizedBox(width: 8),
                _periodChip(
                  reportCtrl,
                  ReportPeriodType.custom,
                  s.periodCustom,
                ),
              ],
            ),
          ),

          // Period Navigator or Custom Filter Bar
          if (reportCtrl.periodType != ReportPeriodType.custom)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left_rounded),
                    onPressed: () => reportCtrl.stepPeriod(-1),
                  ),
                  Expanded(
                    child: Text(
                      _periodLabel(reportCtrl, s),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right_rounded),
                    onPressed: () => reportCtrl.stepPeriod(1),
                  ),
                ],
              ),
            )
          else
            _CustomFilterBar(reportCtrl: reportCtrl),

          // Report Body
          Expanded(
            child: reportCtrl.isLoading && summary == null
                ? const Center(child: CircularProgressIndicator())
                : summary == null
                    ? EmptyStateWidget(
                        icon: Icons.bar_chart_rounded,
                        title: s.reportNotAvailable,
                        subtitle: s.pullDownToReload,
                      )
                    : RefreshIndicator(
                        onRefresh: () => reportCtrl.loadReport(),
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
                          children: [
                            // Summary Metrics
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.netCashFlow,
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelLarge
                                          ?.copyWith(color: cs.onSurfaceVariant),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      CurrencyFormatter.formatIdr(
                                        summary.netCashFlow,
                                        showSign: true,
                                      ),
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            color: summary.netCashFlow >= 0
                                                ? appColors.income
                                                : appColors.expense,
                                          ),
                                    ),
                                    const SizedBox(height: 14),
                                    IncomeVsExpenseChart(
                                      income: summary.totalIncome,
                                      expense: summary.totalExpense,
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            // Previous Month Comparison (Monthly Report)
                            if (summary.previousComparison != null) ...[
                              const SizedBox(height: 12),
                              _PreviousComparisonCard(
                                comparison: summary.previousComparison!,
                              ),
                            ],

                            // Period Comparison Chart (Weekly / Monthly / Yearly / Custom)
                            if (summary.series.length > 1) ...[
                              const SizedBox(height: 12),
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _chartTitle(reportCtrl.periodType, s),
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium,
                                      ),
                                      const SizedBox(height: 12),
                                      PeriodTrendBarChart(
                                        buckets: summary.series,
                                        showIncomeAndExpense: true,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],

                            // Expense Category Breakdown
                            const SizedBox(height: 12),
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.expenseBreakdownTitle,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                    const SizedBox(height: 12),
                                    CategoryDonutChart(
                                      items: summary.expenseBreakdown,
                                      totalAmount: summary.totalExpense,
                                      centerLabel: s.expense,
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            // Transactions List in Period
                            const SizedBox(height: 16),
                            Text(
                              s.transactionListCount(
                                summary.transactions.length,
                              ),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 8),
                            if (summary.transactions.isEmpty)
                              Card(
                                child: EmptyStateWidget(
                                  icon: Icons.event_busy_rounded,
                                  title: s.noTransactionsInPeriodTitle,
                                  subtitle: s.noTransactionsInPeriodSub,
                                ),
                              )
                            else
                              Card(
                                child: Column(
                                  children: summary.transactions.map((tx) {
                                    final cat = catCtrl.byId[tx.categoryId];
                                    final catColor =
                                        Color(cat?.colorValue ?? 0xFF607D8B);
                                    return ListTile(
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
                                      ),
                                      subtitle: Text(
                                        '${s.localizeCategoryName(cat)} • ${AppDateUtils.formatShort(tx.date, locale: s.localeTag)}',
                                      ),
                                      trailing: Text(
                                        CurrencyFormatter.formatIdr(
                                          tx.isIncome ? tx.amount : -tx.amount,
                                          showSign: true,
                                        ),
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: tx.isIncome
                                              ? appColors.income
                                              : appColors.expense,
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                          ],
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _periodChip(
    ReportController ctrl,
    ReportPeriodType type,
    String label,
  ) {
    return ChoiceChip(
      label: Text(label),
      selected: ctrl.periodType == type,
      onSelected: (_) => ctrl.setPeriodType(type),
    );
  }

  String _periodLabel(ReportController ctrl, AppStrings s) {
    final (start, end) = ctrl.activeRange;
    return switch (ctrl.periodType) {
      ReportPeriodType.daily =>
        AppDateUtils.formatFull(start, locale: s.localeTag),
      ReportPeriodType.weekly =>
        '${AppDateUtils.formatShort(start, locale: s.localeTag)} – ${AppDateUtils.formatShort(end, locale: s.localeTag)}',
      ReportPeriodType.monthly =>
        AppDateUtils.formatMonthYear(start, locale: s.localeTag),
      ReportPeriodType.yearly => s.yearLabel(start.year),
      ReportPeriodType.custom =>
        '${AppDateUtils.formatShort(start, locale: s.localeTag)} – ${AppDateUtils.formatShort(end, locale: s.localeTag)}',
    };
  }

  String _chartTitle(ReportPeriodType type, AppStrings s) {
    return switch (type) {
      ReportPeriodType.weekly => s.chartWeeklyTitle,
      ReportPeriodType.monthly => s.chartMonthlyTitle,
      ReportPeriodType.yearly => s.chartYearlyTitle,
      ReportPeriodType.custom => s.chartCustomTitle,
      ReportPeriodType.daily => s.chartDailyTitle,
    };
  }

  Future<void> _handleExport(BuildContext context, String action) async {
    final s = AppStrings.of(context);
    final ctrl = context.read<ReportController>();
    try {
      final isXlsx = action.contains('xlsx');
      final saveToDevice = action.contains('save');
      final allTx = action.startsWith('all_');
      final result = await ctrl.exportCurrentReport(
        format: isXlsx ? 'xlsx' : 'csv',
        saveToDevice: saveToDevice,
        exportAllTransactions: allTx,
      );
      if (!context.mounted) return;
      if (result != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(s.exportSuccess(result))),
        );
      }
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.exportFailed(e))),
      );
    }
  }
}

class _PreviousComparisonCard extends StatelessWidget {
  final PreviousPeriodComparison comparison;

  const _PreviousComparisonCard({required this.comparison});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final appColors = context.appColors;
    final expPct = comparison.expenseChangePercent;
    final incPct = comparison.incomeChangePercent;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.prevMonthComparison,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _DeltaTile(
                    label: s.income,
                    delta: comparison.incomeDelta,
                    percent: incPct,
                    positiveIsGood: true,
                    goodColor: appColors.income,
                    badColor: appColors.expense,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _DeltaTile(
                    label: s.expense,
                    delta: comparison.expenseDelta,
                    percent: expPct,
                    positiveIsGood: false,
                    goodColor: appColors.income,
                    badColor: appColors.expense,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DeltaTile extends StatelessWidget {
  final String label;
  final int delta;
  final double? percent;
  final bool positiveIsGood;
  final Color goodColor;
  final Color badColor;

  const _DeltaTile({
    required this.label,
    required this.delta,
    required this.percent,
    required this.positiveIsGood,
    required this.goodColor,
    required this.badColor,
  });

  @override
  Widget build(BuildContext context) {
    final isGood = positiveIsGood ? delta >= 0 : delta <= 0;
    final color = delta == 0
        ? Theme.of(context).colorScheme.onSurfaceVariant
        : (isGood ? goodColor : badColor);
    final pctText = percent == null
        ? ''
        : ' (${percent! >= 0 ? '+' : ''}${percent!.toStringAsFixed(1)}%)';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelSmall),
          const SizedBox(height: 4),
          Text(
            '${CurrencyFormatter.formatIdr(delta, showSign: true)}$pctText',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
          ),
        ],
      ),
    );
  }
}

class _CustomFilterBar extends StatelessWidget {
  final ReportController reportCtrl;

  const _CustomFilterBar({required this.reportCtrl});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final catCtrl = context.watch<CategoryController>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.calendar_today_rounded, size: 16),
                  label: Text(
                    AppDateUtils.formatShort(
                      reportCtrl.customStart,
                      locale: s.localeTag,
                    ),
                  ),
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: reportCtrl.customStart,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (d != null) {
                      reportCtrl.setCustomFilters(start: d);
                    }
                  },
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6),
                child: Text('–'),
              ),
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.calendar_today_rounded, size: 16),
                  label: Text(
                    AppDateUtils.formatShort(
                      reportCtrl.customEnd,
                      locale: s.localeTag,
                    ),
                  ),
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: reportCtrl.customEnd,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (d != null) {
                      reportCtrl.setCustomFilters(end: d);
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<TransactionType?>(
                  initialValue: reportCtrl.customTypeFilter,
                  isDense: true,
                  decoration: InputDecoration(
                    labelText: s.typeLabel,
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  items: [
                    DropdownMenuItem(value: null, child: Text(s.allTypes)),
                    DropdownMenuItem(
                      value: TransactionType.income,
                      child: Text(s.income),
                    ),
                    DropdownMenuItem(
                      value: TransactionType.expense,
                      child: Text(s.expense),
                    ),
                  ],
                  onChanged: (v) {
                    reportCtrl.setCustomFilters(
                      type: v,
                      clearType: v == null,
                    );
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<String?>(
                  initialValue: reportCtrl.customCategoryIdFilter,
                  isDense: true,
                  decoration: InputDecoration(
                    labelText: s.category,
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  items: [
                    DropdownMenuItem<String?>(
                      value: null,
                      child: Text(s.allCategories),
                    ),
                    ...catCtrl.categories.map(
                      (c) => DropdownMenuItem<String?>(
                        value: c.id,
                        child: Text(
                          s.localizeCategoryName(c),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  onChanged: (v) {
                    reportCtrl.setCustomFilters(
                      categoryId: v,
                      clearCategory: v == null,
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
