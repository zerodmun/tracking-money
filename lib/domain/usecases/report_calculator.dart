import '../../core/utils/date_utils.dart';
import '../../data/models/category_model.dart';
import '../../data/models/transaction_model.dart';
import '../entities/financial_report.dart';

class ReportCalculator {
  ReportCalculator._();

  static FinancialReportSummary calculate({
    required ReportPeriodType periodType,
    required DateTime startDate,
    required DateTime endDate,
    required List<TransactionModel> transactions,
    required Map<String, CategoryModel> categoriesById,
    List<TransactionModel>? previousPeriodTransactions,
  }) {
    final startMs = startDate.millisecondsSinceEpoch;
    final endMs = endDate.millisecondsSinceEpoch;

    // Deduplicate by transaction ID and enforce strict inclusive boundary [startMs, endMs]
    final seenIds = <String>{};
    final validTx = <TransactionModel>[];
    for (final tx in transactions) {
      if (tx.isDeleted) continue;
      if (tx.transactionDate < startMs || tx.transactionDate > endMs) continue;
      if (seenIds.add(tx.id)) {
        validTx.add(tx);
      }
    }

    int totalIncome = 0;
    int totalExpense = 0;
    for (final tx in validTx) {
      if (tx.isIncome) {
        totalIncome += tx.amount;
      } else {
        totalExpense += tx.amount;
      }
    }

    final expenseBreakdown = _buildCategoryBreakdown(
      transactions: validTx.where((t) => t.isExpense),
      total: totalExpense,
      categoriesById: categoriesById,
      type: TransactionType.expense,
    );

    final incomeBreakdown = _buildCategoryBreakdown(
      transactions: validTx.where((t) => t.isIncome),
      total: totalIncome,
      categoriesById: categoriesById,
      type: TransactionType.income,
    );

    final series = _buildSeries(
      periodType: periodType,
      startDate: startDate,
      endDate: endDate,
      transactions: validTx,
    );

    PreviousPeriodComparison? comparison;
    if (previousPeriodTransactions != null) {
      int prevIncome = 0;
      int prevExpense = 0;
      final prevSeen = <String>{};
      for (final tx in previousPeriodTransactions) {
        if (tx.isDeleted || !prevSeen.add(tx.id)) continue;
        if (tx.isIncome) {
          prevIncome += tx.amount;
        } else {
          prevExpense += tx.amount;
        }
      }
      comparison = PreviousPeriodComparison(
        previousIncome: prevIncome,
        previousExpense: prevExpense,
        incomeDelta: totalIncome - prevIncome,
        expenseDelta: totalExpense - prevExpense,
        incomeChangePercent: prevIncome == 0
            ? null
            : ((totalIncome - prevIncome) * 100.0) / prevIncome,
        expenseChangePercent: prevExpense == 0
            ? null
            : ((totalExpense - prevExpense) * 100.0) / prevExpense,
      );
    }

    return FinancialReportSummary(
      periodType: periodType,
      startDate: startDate,
      endDate: endDate,
      totalIncome: totalIncome,
      totalExpense: totalExpense,
      expenseBreakdown: expenseBreakdown,
      incomeBreakdown: incomeBreakdown,
      series: series,
      transactions: validTx,
      previousComparison: comparison,
    );
  }

  static List<CategoryBreakdownItem> _buildCategoryBreakdown({
    required Iterable<TransactionModel> transactions,
    required int total,
    required Map<String, CategoryModel> categoriesById,
    required TransactionType type,
  }) {
    final amountByCategory = <String, int>{};
    final countByCategory = <String, int>{};

    for (final tx in transactions) {
      amountByCategory[tx.categoryId] =
          (amountByCategory[tx.categoryId] ?? 0) + tx.amount;
      countByCategory[tx.categoryId] =
          (countByCategory[tx.categoryId] ?? 0) + 1;
    }

    final items = amountByCategory.entries.map((entry) {
      final cat = categoriesById[entry.key] ??
          CategoryMapHelper.fallbackCategory(entry.key, type);
      final pct = total > 0 ? (entry.value * 100.0) / total : 0.0;
      return CategoryBreakdownItem(
        categoryId: entry.key,
        categoryName: cat.name,
        iconKey: cat.iconKey,
        colorValue: cat.colorValue,
        totalAmount: entry.value,
        transactionCount: countByCategory[entry.key] ?? 0,
        percentage: pct,
      );
    }).toList();

    items.sort((a, b) => b.totalAmount.compareTo(a.totalAmount));
    return items;
  }

  static List<PeriodBucket> _buildSeries({
    required ReportPeriodType periodType,
    required DateTime startDate,
    required DateTime endDate,
    required List<TransactionModel> transactions,
  }) {
    switch (periodType) {
      case ReportPeriodType.daily:
        return [
          PeriodBucket(
            label: AppDateUtils.formatDayMonth(startDate),
            start: startDate,
            end: endDate,
            income: transactions
                .where((t) => t.isIncome)
                .fold(0, (s, t) => s + t.amount),
            expense: transactions
                .where((t) => t.isExpense)
                .fold(0, (s, t) => s + t.amount),
          ),
        ];

      case ReportPeriodType.weekly:
        const dayLabels = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
        final monday = AppDateUtils.startOfWeekMonday(startDate);
        return List.generate(7, (i) {
          final dayStart = AppDateUtils.startOfDay(monday.add(Duration(days: i)));
          final dayEnd = AppDateUtils.endOfDay(dayStart);
          int inc = 0;
          int exp = 0;
          for (final tx in transactions) {
            if (tx.transactionDate >= dayStart.millisecondsSinceEpoch &&
                tx.transactionDate <= dayEnd.millisecondsSinceEpoch) {
              if (tx.isIncome) {
                inc += tx.amount;
              } else {
                exp += tx.amount;
              }
            }
          }
          return PeriodBucket(
            label: dayLabels[i],
            start: dayStart,
            end: dayEnd,
            income: inc,
            expense: exp,
          );
        });

      case ReportPeriodType.monthly:
        final daysInMonth = DateTime(startDate.year, startDate.month + 1, 0).day;
        final incByDay = List<int>.filled(daysInMonth, 0);
        final expByDay = List<int>.filled(daysInMonth, 0);
        for (final tx in transactions) {
          final d = tx.date;
          if (d.year == startDate.year && d.month == startDate.month) {
            final idx = d.day - 1;
            if (idx >= 0 && idx < daysInMonth) {
              if (tx.isIncome) {
                incByDay[idx] += tx.amount;
              } else {
                expByDay[idx] += tx.amount;
              }
            }
          }
        }
        return List.generate(daysInMonth, (i) {
          final d = DateTime(startDate.year, startDate.month, i + 1);
          return PeriodBucket(
            label: '${i + 1}',
            start: AppDateUtils.startOfDay(d),
            end: AppDateUtils.endOfDay(d),
            income: incByDay[i],
            expense: expByDay[i],
          );
        });

      case ReportPeriodType.yearly:
        const monthLabels = [
          'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
          'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
        ];
        final incByMonth = List<int>.filled(12, 0);
        final expByMonth = List<int>.filled(12, 0);
        for (final tx in transactions) {
          final d = tx.date;
          if (d.year == startDate.year) {
            final idx = d.month - 1;
            if (tx.isIncome) {
              incByMonth[idx] += tx.amount;
            } else {
              expByMonth[idx] += tx.amount;
            }
          }
        }
        return List.generate(12, (i) {
          final mStart = DateTime(startDate.year, i + 1, 1);
          return PeriodBucket(
            label: monthLabels[i],
            start: mStart,
            end: AppDateUtils.endOfMonth(mStart),
            income: incByMonth[i],
            expense: expByMonth[i],
          );
        });

      case ReportPeriodType.custom:
        final totalDays = endDate.difference(startDate).inDays + 1;
        if (totalDays <= 31) {
          return List.generate(totalDays.clamp(1, 31), (i) {
            final d = AppDateUtils.startOfDay(startDate.add(Duration(days: i)));
            final dEnd = AppDateUtils.endOfDay(d);
            int inc = 0;
            int exp = 0;
            for (final tx in transactions) {
              if (tx.transactionDate >= d.millisecondsSinceEpoch &&
                  tx.transactionDate <= dEnd.millisecondsSinceEpoch) {
                if (tx.isIncome) {
                  inc += tx.amount;
                } else {
                  exp += tx.amount;
                }
              }
            }
            return PeriodBucket(
              label: '${d.day}/${d.month}',
              start: d,
              end: dEnd,
              income: inc,
              expense: exp,
            );
          });
        }
        // Group by month for long custom ranges
        final buckets = <String, PeriodBucket>{};
        var cursor = DateTime(startDate.year, startDate.month, 1);
        final limit = DateTime(endDate.year, endDate.month, 1);
        while (!cursor.isAfter(limit)) {
          final key = '${cursor.year}-${cursor.month}';
          buckets[key] = PeriodBucket(
            label: '${cursor.month}/${cursor.year % 100}',
            start: cursor,
            end: AppDateUtils.endOfMonth(cursor),
            income: 0,
            expense: 0,
          );
          cursor = DateTime(cursor.year, cursor.month + 1, 1);
        }
        for (final tx in transactions) {
          final d = tx.date;
          final key = '${d.year}-${d.month}';
          final existing = buckets[key];
          if (existing != null) {
            buckets[key] = PeriodBucket(
              label: existing.label,
              start: existing.start,
              end: existing.end,
              income: existing.income + (tx.isIncome ? tx.amount : 0),
              expense: existing.expense + (tx.isExpense ? tx.amount : 0),
            );
          }
        }
        return buckets.values.toList(growable: false);
    }
  }
}
