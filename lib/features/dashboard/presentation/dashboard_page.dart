import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_strings.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/lightweight_charts.dart';
import '../../../shared/widgets/skeleton_widgets.dart';
import '../../authentication/application/auth_controller.dart';
import '../../synchronization/application/sync_controller.dart';
import '../application/dashboard_controller.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  String _formatDisplayName(String? email, String fallback) {
    final raw = (email?.split('@').first ?? fallback)
        .replaceAll(RegExp(r'[._-]+'), ' ')
        .trim();
    if (raw.isEmpty) return fallback;
    return raw
        .split(RegExp(r'\s+'))
        .map((w) => w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final dashCtrl = context.watch<DashboardController>();
    final syncCtrl = context.watch<SyncController>();
    final authCtrl = context.watch<AuthController>();
    final snapshot = dashCtrl.snapshot;
    final filteredTotals = dashCtrl.filteredTotals;
    final cs = Theme.of(context).colorScheme;

    final displayName = _formatDisplayName(authCtrl.email, s.defaultUserName);
    final showSkeleton = syncCtrl.showSyncSkeleton ||
        (dashCtrl.isLoading && snapshot.monthlyTrend.isEmpty);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => dashCtrl.refresh(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
            children: [
              // Greeting Header
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.welcomeGreeting,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              if (showSkeleton)
                const DashboardSkeleton()
              else ...[
                // 1. Main Balance Card (with Monthly / Yearly filter icon)
                _BalanceHeroCard(
                  balance: filteredTotals.balance,
                  totalIncome: filteredTotals.totalIncome,
                  totalExpense: filteredTotals.totalExpense,
                  selectedFilter: dashCtrl.balanceFilter,
                  onFilterChanged: dashCtrl.setBalanceFilter,
                ),
                const SizedBox(height: 14),

                // 2. 2x2 Financial Overview Cards
                Row(
                  children: [
                    Expanded(
                      child: _OverviewStatCard(
                        label: s.today,
                        amount: snapshot.todayExpense,
                        icon: Icons.today_rounded,
                        iconColor: const Color(0xFFEF4444),
                        badgeBg: const Color(0xFFFEF2F2),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _OverviewStatCard(
                        label: s.thisWeek,
                        amount: snapshot.weekExpense,
                        icon: Icons.date_range_rounded,
                        iconColor: const Color(0xFF5B5CE6),
                        badgeBg: const Color(0xFFEEF0FF),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _OverviewStatCard(
                        label: s.thisMonth,
                        amount: snapshot.monthExpense,
                        icon: Icons.calendar_month_rounded,
                        iconColor: const Color(0xFF0EA5E9),
                        badgeBg: const Color(0xFFE0F2FE),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _OverviewStatCard(
                        label: s.thisYear,
                        amount: snapshot.yearExpense,
                        icon: Icons.event_note_rounded,
                        iconColor: const Color(0xFF10B981),
                        badgeBg: const Color(0xFFECFDF5),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // 3. Analytics Charts
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.incomeVsExpense,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 14),
                        IncomeVsExpenseChart(
                          income: filteredTotals.totalIncome,
                          expense: filteredTotals.totalExpense,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.expenseByCategoryThisMonth,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        CategoryDonutChart(
                          items: snapshot.monthlyExpenseBreakdown,
                          totalAmount: snapshot.monthExpense,
                          centerLabel: s.thisMonth,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.dailyExpenseTrendTitle,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        PeriodTrendBarChart(
                          buckets: snapshot.dailyExpenseTrend,
                          showIncomeAndExpense: false,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.monthlyFinancialTrendTitle(DateTime.now().year),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        PeriodTrendBarChart(
                          buckets: snapshot.monthlyTrend,
                          showIncomeAndExpense: true,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _BalanceHeroCard extends StatelessWidget {
  final int balance;
  final int totalIncome;
  final int totalExpense;
  final BalanceFilterPeriod selectedFilter;
  final ValueChanged<BalanceFilterPeriod> onFilterChanged;

  const _BalanceHeroCard({
    required this.balance,
    required this.totalIncome,
    required this.totalExpense,
    required this.selectedFilter,
    required this.onFilterChanged,
  });

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;
    final accent = AppTheme.brandAccent(brightness);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppTheme.brandHeroDecoration(brightness, borderRadius: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                s.totalBalance,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
              ),
              PopupMenuButton<BalanceFilterPeriod>(
                tooltip: s.filterBalanceTooltip,
                initialValue: selectedFilter,
                onSelected: onFilterChanged,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                itemBuilder: (ctx) => [
                  PopupMenuItem<BalanceFilterPeriod>(
                    value: BalanceFilterPeriod.monthly,
                    child: Row(
                      children: [
                        Icon(
                          selectedFilter == BalanceFilterPeriod.monthly
                              ? Icons.check_rounded
                              : Icons.calendar_month_rounded,
                          size: 18,
                          color: selectedFilter == BalanceFilterPeriod.monthly
                              ? accent
                              : Theme.of(ctx).colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          s.filterMonthly,
                          style: TextStyle(
                            fontWeight:
                                selectedFilter == BalanceFilterPeriod.monthly
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuItem<BalanceFilterPeriod>(
                    value: BalanceFilterPeriod.yearly,
                    child: Row(
                      children: [
                        Icon(
                          selectedFilter == BalanceFilterPeriod.yearly
                              ? Icons.check_rounded
                              : Icons.event_note_rounded,
                          size: 18,
                          color: selectedFilter == BalanceFilterPeriod.yearly
                              ? accent
                              : Theme.of(ctx).colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          s.filterYearly,
                          style: TextStyle(
                            fontWeight:
                                selectedFilter == BalanceFilterPeriod.yearly
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: isDark
                        ? accent.withValues(alpha: 0.24)
                        : Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(
                    Icons.filter_list_rounded,
                    size: 19,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            CurrencyFormatter.formatIdr(balance),
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _HeroMetric(
                  icon: Icons.arrow_downward_rounded,
                  label: s.totalIncome,
                  amount: CurrencyFormatter.formatIdr(totalIncome),
                  accent: const Color(0xFF4ADE80),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _HeroMetric(
                  icon: Icons.arrow_upward_rounded,
                  label: s.totalExpense,
                  amount: CurrencyFormatter.formatIdr(totalExpense),
                  accent: const Color(0xFFF87171),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  final IconData icon;
  final String label;
  final String amount;
  final Color accent;

  const _HeroMetric({
    required this.icon,
    required this.label,
    required this.amount,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: isDark ? 0.08 : 0.14),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: accent),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.84),
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            amount,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}

class _OverviewStatCard extends StatelessWidget {
  final String label;
  final int amount;
  final IconData icon;
  final Color iconColor;
  final Color badgeBg;

  const _OverviewStatCard({
    required this.label,
    required this.amount,
    required this.icon,
    required this.iconColor,
    required this.badgeBg,
  });

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: isDark ? iconColor.withValues(alpha: 0.16) : badgeBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 21, color: iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    CurrencyFormatter.formatCompactIdr(
                      amount,
                      isEnglish: s.isEnglish,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
