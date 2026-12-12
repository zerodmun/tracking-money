import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tracking_money/core/constants/default_categories.dart';
import 'package:tracking_money/core/utils/currency_formatter.dart';
import 'package:tracking_money/core/utils/date_utils.dart';
import 'package:tracking_money/data/models/transaction_model.dart';
import 'package:tracking_money/domain/entities/financial_report.dart';
import 'package:tracking_money/domain/usecases/report_calculator.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  final categories = {
    for (final c in DefaultCategories.buildInitialCategories(0)) c.id: c,
  };

  TransactionModel makeTx({
    required String id,
    required int amount,
    required TransactionType type,
    required String categoryId,
    required DateTime date,
    int? deletedAt,
  }) {
    final ms = date.millisecondsSinceEpoch;
    return TransactionModel(
      id: id,
      title: 'Tx $id',
      amount: amount,
      type: type,
      categoryId: categoryId,
      transactionDate: ms,
      createdAt: ms,
      updatedAt: ms,
      deletedAt: deletedAt,
    );
  }

  group('CurrencyFormatter (integer IDR)', () {
    test('formats Rupiah integers accurately', () {
      expect(CurrencyFormatter.formatIdr(150000), 'Rp 150.000');
      expect(CurrencyFormatter.formatIdr(0), 'Rp 0');
      expect(CurrencyFormatter.formatIdr(-50000), '-Rp 50.000');
      expect(CurrencyFormatter.formatIdr(50000, showSign: true), '+Rp 50.000');
    });

    test('parses Indonesian, US, and raw Excel Rupiah strings', () {
      expect(CurrencyFormatter.parseIdrString('Rp 1.250.000'), 1250000);
      expect(CurrencyFormatter.parseIdrString('1.250.000,00'), 1250000);
      expect(CurrencyFormatter.parseIdrString('1,250,000.00'), 1250000);
      expect(CurrencyFormatter.parseIdrString('50000.0'), 50000);
      expect(CurrencyFormatter.parseIdrString('abc'), isNull);
    });
  });

  group('DateUtils Monday-to-Sunday Week Definition', () {
    test('computes Monday start and Sunday end accurately', () {
      // Wednesday, 2026-12-09
      final wed = DateTime(2026, 12, 9, 14, 30);
      final monday = AppDateUtils.startOfWeekMonday(wed);
      final sunday = AppDateUtils.endOfWeekSunday(wed);

      expect(monday.weekday, DateTime.monday);
      expect(monday, DateTime(2026, 12, 7, 0, 0, 0));
      expect(sunday.weekday, DateTime.sunday);
      expect(sunday.year, 2026);
      expect(sunday.month, 12);
      expect(sunday.day, 13);
    });
  });

  group('ReportCalculator — Daily, Weekly, Monthly, Yearly, Category', () {
    test('calculates balance, income, expense, and ignores deleted or duplicate IDs', () {
      final day = DateTime(2026, 12, 10, 10, 0);
      final txs = [
        makeTx(id: '1', amount: 5000000, type: TransactionType.income, categoryId: 'inc_pemasukan', date: day),
        makeTx(id: '1', amount: 5000000, type: TransactionType.income, categoryId: 'inc_pemasukan', date: day), // duplicate ID
        makeTx(id: '2', amount: 150000, type: TransactionType.expense, categoryId: 'exp_kebutuhan_pokok', date: day),
        makeTx(id: '3', amount: 50000, type: TransactionType.expense, categoryId: 'exp_perawatan', date: day),
        makeTx(id: '4', amount: 999999, type: TransactionType.expense, categoryId: 'exp_kebutuhan_pokok', date: day, deletedAt: 12345),
      ];

      final report = ReportCalculator.calculate(
        periodType: ReportPeriodType.daily,
        startDate: AppDateUtils.startOfDay(day),
        endDate: AppDateUtils.endOfDay(day),
        transactions: txs,
        categoriesById: categories,
      );

      expect(report.totalIncome, 5000000);
      expect(report.totalExpense, 200000);
      expect(report.netCashFlow, 4800000);
      expect(report.expenseBreakdown.length, 2);
      expect(report.expenseBreakdown.first.categoryId, 'exp_kebutuhan_pokok');
      expect(report.expenseBreakdown.first.totalAmount, 150000);
      expect(report.expenseBreakdown.first.percentage, closeTo(75.0, 0.01));
    });

    test('builds 7-day Monday-to-Sunday weekly series', () {
      final anchor = DateTime(2026, 12, 9); // Wednesday
      final start = AppDateUtils.startOfWeekMonday(anchor); // Mon Dec 7
      final end = AppDateUtils.endOfWeekSunday(anchor); // Sun Dec 13

      final txs = [
        makeTx(id: 'm', amount: 30000, type: TransactionType.expense, categoryId: 'exp_food', date: DateTime(2026, 12, 7, 9)),
        makeTx(id: 's', amount: 70000, type: TransactionType.expense, categoryId: 'exp_food', date: DateTime(2026, 12, 13, 20)),
        makeTx(id: 'out', amount: 500000, type: TransactionType.expense, categoryId: 'exp_food', date: DateTime(2026, 12, 14, 1)),
      ];

      final report = ReportCalculator.calculate(
        periodType: ReportPeriodType.weekly,
        startDate: start,
        endDate: end,
        transactions: txs,
        categoriesById: categories,
      );

      expect(report.series.length, 7);
      expect(report.series.first.label, 'Sen');
      expect(report.series.first.expense, 30000);
      expect(report.series.last.label, 'Min');
      expect(report.series.last.expense, 70000);
      expect(report.totalExpense, 100000); // Dec 14 excluded
    });

    test('computes monthly comparison with previous month', () {
      final decStart = AppDateUtils.startOfMonth(DateTime(2026, 12, 1));
      final decEnd = AppDateUtils.endOfMonth(DateTime(2026, 12, 1));

      final decTxs = [
        makeTx(id: 'd1', amount: 10000000, type: TransactionType.income, categoryId: 'inc_salary', date: DateTime(2026, 12, 1)),
        makeTx(id: 'd2', amount: 3000000, type: TransactionType.expense, categoryId: 'exp_household', date: DateTime(2026, 12, 5)),
      ];
      final novTxs = [
        makeTx(id: 'n1', amount: 8000000, type: TransactionType.income, categoryId: 'inc_salary', date: DateTime(2026, 11, 1)),
        makeTx(id: 'n2', amount: 4000000, type: TransactionType.expense, categoryId: 'exp_household', date: DateTime(2026, 11, 5)),
      ];

      final report = ReportCalculator.calculate(
        periodType: ReportPeriodType.monthly,
        startDate: decStart,
        endDate: decEnd,
        transactions: decTxs,
        categoriesById: categories,
        previousPeriodTransactions: novTxs,
      );

      expect(report.previousComparison, isNotNull);
      expect(report.previousComparison!.incomeDelta, 2000000);
      expect(report.previousComparison!.expenseDelta, -1000000);
      expect(report.previousComparison!.incomeChangePercent, closeTo(25.0, 0.01));
      expect(report.previousComparison!.expenseChangePercent, closeTo(-25.0, 0.01));
    });

    test('builds 12-month yearly report aggregation', () {
      final yStart = AppDateUtils.startOfYear(DateTime(2026, 1, 1));
      final yEnd = AppDateUtils.endOfYear(DateTime(2026, 1, 1));

      final txs = [
        makeTx(id: 'jan', amount: 5000000, type: TransactionType.income, categoryId: 'inc_salary', date: DateTime(2026, 1, 25)),
        makeTx(id: 'jun', amount: 1200000, type: TransactionType.expense, categoryId: 'exp_travel', date: DateTime(2026, 6, 12)),
        makeTx(id: 'dec', amount: 800000, type: TransactionType.expense, categoryId: 'exp_shopping', date: DateTime(2026, 12, 2)),
      ];

      final report = ReportCalculator.calculate(
        periodType: ReportPeriodType.yearly,
        startDate: yStart,
        endDate: yEnd,
        transactions: txs,
        categoriesById: categories,
      );

      expect(report.series.length, 12);
      expect(report.series[0].income, 5000000);
      expect(report.series[5].expense, 1200000);
      expect(report.series[11].expense, 800000);
      expect(report.netCashFlow, 3000000);
    });
  });
}
