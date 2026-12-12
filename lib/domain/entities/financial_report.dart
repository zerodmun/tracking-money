import '../../data/models/category_model.dart';
import '../../data/models/transaction_model.dart';

enum ReportPeriodType {
  daily,
  weekly,
  monthly,
  yearly,
  custom,
}

class CategoryBreakdownItem {
  final String categoryId;
  final String categoryName;
  final String iconKey;
  final int colorValue;
  final int totalAmount;
  final int transactionCount;
  final double percentage; // 0.0 - 100.0

  const CategoryBreakdownItem({
    required this.categoryId,
    required this.categoryName,
    required this.iconKey,
    required this.colorValue,
    required this.totalAmount,
    required this.transactionCount,
    required this.percentage,
  });
}

class PeriodBucket {
  final String label;
  final DateTime start;
  final DateTime end;
  final int income;
  final int expense;

  const PeriodBucket({
    required this.label,
    required this.start,
    required this.end,
    required this.income,
    required this.expense,
  });

  int get net => income - expense;
}

class PreviousPeriodComparison {
  final int previousIncome;
  final int previousExpense;
  final int incomeDelta;
  final int expenseDelta;
  final double? incomeChangePercent;
  final double? expenseChangePercent;

  const PreviousPeriodComparison({
    required this.previousIncome,
    required this.previousExpense,
    required this.incomeDelta,
    required this.expenseDelta,
    this.incomeChangePercent,
    this.expenseChangePercent,
  });
}

class FinancialReportSummary {
  final ReportPeriodType periodType;
  final DateTime startDate;
  final DateTime endDate;
  final int totalIncome;
  final int totalExpense;
  final List<CategoryBreakdownItem> expenseBreakdown;
  final List<CategoryBreakdownItem> incomeBreakdown;
  final List<PeriodBucket> series;
  final List<TransactionModel> transactions;
  final PreviousPeriodComparison? previousComparison;

  const FinancialReportSummary({
    required this.periodType,
    required this.startDate,
    required this.endDate,
    required this.totalIncome,
    required this.totalExpense,
    required this.expenseBreakdown,
    required this.incomeBreakdown,
    required this.series,
    required this.transactions,
    this.previousComparison,
  });

  int get netCashFlow => totalIncome - totalExpense;
}

class CategoryMapHelper {
  static CategoryModel fallbackCategory(String id, TransactionType type) {
    return CategoryModel(
      id: id,
      name: 'Other',
      type: type,
      iconKey: 'category',
      colorValue: 0xFF607D8B,
      createdAt: 0,
      updatedAt: 0,
    );
  }
}
