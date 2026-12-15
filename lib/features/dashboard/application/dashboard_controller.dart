import 'package:flutter/foundation.dart';
import '../../../core/utils/date_utils.dart';
import '../../../data/models/category_model.dart';
import '../../../data/models/transaction_model.dart';
import '../../../data/repositories/category_repository.dart';
import '../../../data/repositories/transaction_repository.dart';
import '../../../domain/entities/financial_report.dart';
import '../../../domain/usecases/report_calculator.dart';

enum BalanceFilterPeriod {
  monthly,
  yearly,
}

class DashboardSnapshot {
  final TransactionTotals totals;
  final TransactionTotals monthlyTotals;
  final TransactionTotals yearlyTotals;
  final int todayExpense;
  final int weekExpense;
  final int monthExpense;
  final int yearExpense;
  final List<CategoryBreakdownItem> monthlyExpenseBreakdown;
  final List<PeriodBucket> dailyExpenseTrend;
  final List<PeriodBucket> monthlyTrend;
  final List<TransactionModel> recentTransactions;

  const DashboardSnapshot({
    required this.totals,
    required this.monthlyTotals,
    required this.yearlyTotals,
    required this.todayExpense,
    required this.weekExpense,
    required this.monthExpense,
    required this.yearExpense,
    required this.monthlyExpenseBreakdown,
    required this.dailyExpenseTrend,
    required this.monthlyTrend,
    required this.recentTransactions,
  });

  static const empty = DashboardSnapshot(
    totals: TransactionTotals(totalIncome: 0, totalExpense: 0),
    monthlyTotals: TransactionTotals(totalIncome: 0, totalExpense: 0),
    yearlyTotals: TransactionTotals(totalIncome: 0, totalExpense: 0),
    todayExpense: 0,
    weekExpense: 0,
    monthExpense: 0,
    yearExpense: 0,
    monthlyExpenseBreakdown: [],
    dailyExpenseTrend: [],
    monthlyTrend: [],
    recentTransactions: [],
  );
}

class DashboardController extends ChangeNotifier {
  final TransactionRepository _txRepository;
  final CategoryRepository _catRepository;

  DashboardSnapshot _snapshot = DashboardSnapshot.empty;
  BalanceFilterPeriod _balanceFilter = BalanceFilterPeriod.monthly;
  bool _isLoading = false;
  String? _error;

  DashboardController(this._txRepository, this._catRepository);

  DashboardSnapshot get snapshot => _snapshot;
  BalanceFilterPeriod get balanceFilter => _balanceFilter;
  bool get isLoading => _isLoading;
  String? get error => _error;

  TransactionTotals get filteredTotals =>
      _balanceFilter == BalanceFilterPeriod.monthly
          ? _snapshot.monthlyTotals
          : _snapshot.yearlyTotals;

  void setBalanceFilter(BalanceFilterPeriod period) {
    if (_balanceFilter == period) return;
    _balanceFilter = period;
    notifyListeners();
  }

  Future<void> refresh({DateTime? referenceNow}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final now = referenceNow ?? DateTime.now();
      final todayStart = AppDateUtils.startOfDay(now);
      final todayEnd = AppDateUtils.endOfDay(now);
      final weekStart = AppDateUtils.startOfWeekMonday(now);
      final weekEnd = AppDateUtils.endOfWeekSunday(now);
      final monthStart = AppDateUtils.startOfMonth(now);
      final monthEnd = AppDateUtils.endOfMonth(now);
      final yearStart = AppDateUtils.startOfYear(now);
      final yearEnd = AppDateUtils.endOfYear(now);

      final categories = await _catRepository.getAll();
      final catById = <String, CategoryModel>{
        for (final c in categories) c.id: c,
      };

      final totals = await _txRepository.getTotals();
      final todayExpense =
          await _txRepository.getExpenseTotalInRange(todayStart, todayEnd);
      final weekExpense =
          await _txRepository.getExpenseTotalInRange(weekStart, weekEnd);
      final monthExpense =
          await _txRepository.getExpenseTotalInRange(monthStart, monthEnd);
      final yearExpense =
          await _txRepository.getExpenseTotalInRange(yearStart, yearEnd);

      // This week's transactions for daily expense trend (Mon - Sun)
      final weekTxs = await _txRepository.getByDateRange(
        start: weekStart,
        end: weekEnd,
      );
      final weekReport = ReportCalculator.calculate(
        periodType: ReportPeriodType.weekly,
        startDate: weekStart,
        endDate: weekEnd,
        transactions: weekTxs,
        categoriesById: catById,
      );

      // This month's transactions for category breakdown
      final monthTxs = await _txRepository.getByDateRange(
        start: monthStart,
        end: monthEnd,
      );
      final monthReport = ReportCalculator.calculate(
        periodType: ReportPeriodType.monthly,
        startDate: monthStart,
        endDate: monthEnd,
        transactions: monthTxs,
        categoriesById: catById,
      );

      // Current year transactions for monthly financial trend
      final yearTxs = await _txRepository.getByDateRange(
        start: yearStart,
        end: yearEnd,
      );
      final yearReport = ReportCalculator.calculate(
        periodType: ReportPeriodType.yearly,
        startDate: yearStart,
        endDate: yearEnd,
        transactions: yearTxs,
        categoriesById: catById,
      );

      // Recent 6 transactions
      final recent = await _txRepository.getPaginated(limit: 6, offset: 0);

      _snapshot = DashboardSnapshot(
        totals: totals,
        monthlyTotals: TransactionTotals(
          totalIncome: monthReport.totalIncome,
          totalExpense: monthReport.totalExpense,
        ),
        yearlyTotals: TransactionTotals(
          totalIncome: yearReport.totalIncome,
          totalExpense: yearReport.totalExpense,
        ),
        todayExpense: todayExpense,
        weekExpense: weekExpense,
        monthExpense: monthExpense,
        yearExpense: yearExpense,
        monthlyExpenseBreakdown: monthReport.expenseBreakdown,
        dailyExpenseTrend: weekReport.series,
        monthlyTrend: yearReport.series,
        recentTransactions: recent,
      );
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
