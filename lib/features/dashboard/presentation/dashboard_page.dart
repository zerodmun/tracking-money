import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/lightweight_charts.dart';
import '../../authentication/application/auth_controller.dart';
import '../../synchronization/application/sync_controller.dart';
import '../application/dashboard_controller.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  String _formatDisplayName(String? email) {
    final raw = (email?.split('@').first ?? 'Pengguna')
        .replaceAll(RegExp(r'[._-]+'), ' ')
        .trim();
    if (raw.isEmpty) return 'Pengguna';
    return raw
        .split(RegExp(r'\s+'))
        .map((w) => w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final dashCtrl = context.watch<DashboardController>();
    final syncCtrl = context.watch<SyncController>();
    final authCtrl = context.watch<AuthController>();
    final snapshot = dashCtrl.snapshot;
    final cs = Theme.of(context).colorScheme;

    final displayName = _formatDisplayName(authCtrl.email);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => dashCtrl.refresh(),
          child: dashCtrl.isLoading && snapshot.monthlyTrend.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
                  children: [
                    // Greeting Header (Selamat Datang, Nama berawal huruf kapital)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Selamat Datang,',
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

                    if (syncCtrl.isSyncing) ...[
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              const SizedBox(
                                width: 16,
                                height: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                'Menyinkronkan data dari cloud...',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],

                    // 1. Main Balance Card
                    _BalanceHeroCard(
                      balance: snapshot.totals.balance,
                      totalIncome: snapshot.totals.totalIncome,
                      totalExpense: snapshot.totals.totalExpense,
                    ),
                    const SizedBox(height: 14),

                    // 2. 2x2 Financial Overview Cards (matching Settings card padding & spacing)
                    Row(
                      children: [
                        Expanded(
                          child: _OverviewStatCard(
                            label: 'Hari Ini',
                            amount: snapshot.todayExpense,
                            icon: Icons.today_rounded,
                            iconColor: const Color(0xFFEF4444),
                            badgeBg: const Color(0xFFFEF2F2),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _OverviewStatCard(
                            label: 'Minggu Ini',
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
                            label: 'Bulan Ini',
                            amount: snapshot.monthExpense,
                            icon: Icons.calendar_month_rounded,
                            iconColor: const Color(0xFF0EA5E9),
                            badgeBg: const Color(0xFFE0F2FE),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _OverviewStatCard(
                            label: 'Tahun Ini',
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
                              'Pemasukan vs Pengeluaran',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 14),
                            IncomeVsExpenseChart(
                              income: snapshot.totals.totalIncome,
                              expense: snapshot.totals.totalExpense,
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
                              'Pengeluaran per Kategori (Bulan Ini)',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 12),
                            CategoryDonutChart(
                              items: snapshot.monthlyExpenseBreakdown,
                              totalAmount: snapshot.monthExpense,
                              centerLabel: 'Bulan Ini',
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
                              'Tren Pengeluaran Harian (Senin - Minggu)',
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
                              'Tren Keuangan Bulanan (${DateTime.now().year})',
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

  const _BalanceHeroCard({
    required this.balance,
    required this.totalIncome,
    required this.totalExpense,
  });

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final heroBg = AppTheme.brandHero(brightness);
    final accent = AppTheme.brandAccent(brightness);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: heroBg,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total Saldo',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: Colors.white.withValues(alpha: 0.78),
                    ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.28),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'IDR',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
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
                  label: 'Total Pemasukan',
                  amount: CurrencyFormatter.formatIdr(totalIncome),
                  accent: const Color(0xFF4ADE80),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _HeroMetric(
                  icon: Icons.arrow_upward_rounded,
                  label: 'Total Pengeluaran',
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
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
                        color: Colors.white.withValues(alpha: 0.78),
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
                    CurrencyFormatter.formatCompactIdr(amount),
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
