import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/app_strings.dart';
import '../../core/utils/currency_formatter.dart';
import '../../domain/entities/financial_report.dart';

class IncomeVsExpenseChart extends StatelessWidget {
  final int income;
  final int expense;

  const IncomeVsExpenseChart({
    super.key,
    required this.income,
    required this.expense,
  });

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final appColors = context.appColors;
    final cs = Theme.of(context).colorScheme;
    final maxVal = math.max(income, expense);
    final incRatio = maxVal > 0 ? income / maxVal : 0.0;
    final expRatio = maxVal > 0 ? expense / maxVal : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _BarRow(
          label: s.income,
          amount: CurrencyFormatter.formatIdr(income),
          ratio: incRatio,
          color: appColors.income,
          trackColor: cs.surfaceContainerHighest,
        ),
        const SizedBox(height: 12),
        _BarRow(
          label: s.expense,
          amount: CurrencyFormatter.formatIdr(expense),
          ratio: expRatio,
          color: appColors.expense,
          trackColor: cs.surfaceContainerHighest,
        ),
      ],
    );
  }
}

class _BarRow extends StatelessWidget {
  final String label;
  final String amount;
  final double ratio;
  final Color color;
  final Color trackColor;

  const _BarRow({
    required this.label,
    required this.amount,
    required this.ratio,
    required this.color,
    required this.trackColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodyMedium),
            Text(
              amount,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w600, color: color),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            height: 10,
            child: Stack(
              children: [
                Container(color: trackColor),
                FractionallySizedBox(
                  widthFactor: ratio.clamp(0.0, 1.0),
                  child: Container(color: color),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class CategoryDonutChart extends StatelessWidget {
  final List<CategoryBreakdownItem> items;
  final int totalAmount;
  final String centerLabel;

  const CategoryDonutChart({
    super.key,
    required this.items,
    required this.totalAmount,
    this.centerLabel = 'Total',
  });

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    if (items.isEmpty || totalAmount <= 0) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Text(
            s.noCategoryDataForPeriod,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ),
      );
    }

    final topItems = items.take(6).toList();
    return Column(
      children: [
        SizedBox(
          height: 170,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 156,
                height: 156,
                child: CustomPaint(
                  painter: _DonutPainter(
                    items: topItems,
                    backgroundTrack:
                        Theme.of(context).colorScheme.surfaceContainerHighest,
                  ),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    centerLabel,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    CurrencyFormatter.formatCompactIdr(
                      totalAmount,
                      isEnglish: s.isEnglish,
                    ),
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ...topItems.map((item) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: Color(item.colorValue),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      s.localizeDefaultCategoryLabel(
                        item.categoryId,
                        item.categoryName,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  Text(
                    '${item.percentage.toStringAsFixed(1)}%',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    CurrencyFormatter.formatCompactIdr(
                      item.totalAmount,
                      isEnglish: s.isEnglish,
                    ),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ),
            )),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<CategoryBreakdownItem> items;
  final Color backgroundTrack;

  const _DonutPainter({
    required this.items,
    required this.backgroundTrack,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - 12;
    const strokeWidth = 20.0;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = backgroundTrack;
    canvas.drawCircle(center, radius, trackPaint);

    final total = items.fold<int>(0, (sum, i) => sum + i.totalAmount);
    if (total <= 0) return;

    var startAngle = -math.pi / 2;
    for (final item in items) {
      final sweep = (item.totalAmount / total) * (2 * math.pi);
      if (sweep <= 0) continue;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt
        ..color = Color(item.colorValue);
      canvas.drawArc(
        rect,
        startAngle,
        math.max(sweep - 0.02, 0.01),
        false,
        paint,
      );
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      oldDelegate.items != items;
}

class PeriodTrendBarChart extends StatelessWidget {
  final List<PeriodBucket> buckets;
  final bool showIncomeAndExpense;

  const PeriodTrendBarChart({
    super.key,
    required this.buckets,
    this.showIncomeAndExpense = true,
  });

  @override
  Widget build(BuildContext context) {
    if (buckets.isEmpty) {
      return const SizedBox.shrink();
    }
    final s = AppStrings.of(context);
    final appColors = context.appColors;
    final cs = Theme.of(context).colorScheme;

    int maxValue = 0;
    for (final b in buckets) {
      if (showIncomeAndExpense && b.income > maxValue) maxValue = b.income;
      if (b.expense > maxValue) maxValue = b.expense;
    }

    if (maxValue == 0) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Text(
            s.noActivityForRange,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: cs.onSurfaceVariant,
                ),
          ),
        ),
      );
    }

    final localizedBuckets = buckets
        .map(
          (b) => PeriodBucket(
            label: s.localizeBucketLabel(b.label),
            start: b.start,
            end: b.end,
            income: b.income,
            expense: b.expense,
          ),
        )
        .toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 150,
          child: CustomPaint(
            size: const Size(double.infinity, 150),
            painter: _BarChartPainter(
              buckets: localizedBuckets,
              maxValue: maxValue,
              incomeColor: appColors.income,
              expenseColor: appColors.expense,
              gridColor: cs.outlineVariant.withValues(alpha: 0.4),
              labelColor: cs.onSurfaceVariant,
              showIncomeAndExpense: showIncomeAndExpense,
            ),
          ),
        ),
        if (showIncomeAndExpense) ...[
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _LegendDot(color: appColors.income, label: s.income),
              const SizedBox(width: 16),
              _LegendDot(color: appColors.expense, label: s.expense),
            ],
          ),
        ],
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}

class _BarChartPainter extends CustomPainter {
  final List<PeriodBucket> buckets;
  final int maxValue;
  final Color incomeColor;
  final Color expenseColor;
  final Color gridColor;
  final Color labelColor;
  final bool showIncomeAndExpense;

  const _BarChartPainter({
    required this.buckets,
    required this.maxValue,
    required this.incomeColor,
    required this.expenseColor,
    required this.gridColor,
    required this.labelColor,
    required this.showIncomeAndExpense,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const bottomLabelSpace = 22.0;
    const topPad = 8.0;
    final chartHeight = size.height - bottomLabelSpace - topPad;
    if (chartHeight <= 0 || buckets.isEmpty) return;

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    for (var i = 0; i <= 2; i++) {
      final y = topPad + (chartHeight * i / 2);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final slotWidth = size.width / buckets.length;
    final labelStep = buckets.length > 14 ? 5 : (buckets.length > 10 ? 2 : 1);

    final incPaint = Paint()..color = incomeColor;
    final expPaint = Paint()..color = expenseColor;

    for (var i = 0; i < buckets.length; i++) {
      final bucket = buckets[i];
      final slotLeft = i * slotWidth;
      final baseY = topPad + chartHeight;

      if (showIncomeAndExpense) {
        final barW = math.max(2.0, math.min(10.0, slotWidth * 0.34));
        final centerX = slotLeft + slotWidth / 2;

        final incH = (bucket.income / maxValue) * chartHeight;
        if (incH > 0) {
          canvas.drawRRect(
            RRect.fromRectAndCorners(
              Rect.fromLTWH(centerX - barW - 1, baseY - incH, barW, incH),
              topLeft: const Radius.circular(3),
              topRight: const Radius.circular(3),
            ),
            incPaint,
          );
        }

        final expH = (bucket.expense / maxValue) * chartHeight;
        if (expH > 0) {
          canvas.drawRRect(
            RRect.fromRectAndCorners(
              Rect.fromLTWH(centerX + 1, baseY - expH, barW, expH),
              topLeft: const Radius.circular(3),
              topRight: const Radius.circular(3),
            ),
            expPaint,
          );
        }
      } else {
        final barW = math.max(3.0, math.min(16.0, slotWidth * 0.55));
        final x = slotLeft + (slotWidth - barW) / 2;
        final expH = (bucket.expense / maxValue) * chartHeight;
        if (expH > 0) {
          canvas.drawRRect(
            RRect.fromRectAndCorners(
              Rect.fromLTWH(x, baseY - expH, barW, expH),
              topLeft: const Radius.circular(4),
              topRight: const Radius.circular(4),
            ),
            expPaint,
          );
        }
      }

      if (i % labelStep == 0 || i == buckets.length - 1) {
        final tp = TextPainter(
          text: TextSpan(
            text: bucket.label,
            style: TextStyle(color: labelColor, fontSize: 10),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(
          canvas,
          Offset(slotLeft + (slotWidth - tp.width) / 2, baseY + 5),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BarChartPainter oldDelegate) =>
      oldDelegate.buckets != buckets || oldDelegate.maxValue != maxValue;
}
