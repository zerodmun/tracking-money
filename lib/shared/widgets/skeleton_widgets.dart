import 'package:flutter/material.dart';

/// Smooth pulsing skeleton placeholder used while cloud sync or initial load runs.
class SkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final double borderRadius;
  final Color? color;

  const SkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius = 10,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = color ??
        (isDark ? const Color(0xFF26303D) : const Color(0xFFE4E7F2));
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: baseColor,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }
}

/// Animated pulse wrapper that fades smoothly while cloud sync is in progress.
class SkeletonPulse extends StatefulWidget {
  final Widget child;

  const SkeletonPulse({super.key, required this.child});

  @override
  State<SkeletonPulse> createState() => _SkeletonPulseState();
}

class _SkeletonPulseState extends State<SkeletonPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
    _opacity = Tween<double>(begin: 0.45, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: widget.child,
    );
  }
}

/// Full Dashboard skeleton mirroring the Balance Hero Card, 2x2 stat cards, and chart cards.
class DashboardSkeleton extends StatelessWidget {
  const DashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final heroBone = isDark
        ? const Color(0xFF26303D)
        : const Color(0xFFDCE1F5);
    final innerBone = isDark
        ? const Color(0xFF334155)
        : const Color(0xFFCDD4F0);

    return SkeletonPulse(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Balance Hero Card Skeleton
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: heroBone,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    SkeletonBox(width: 96, height: 14, color: innerBone),
                    SkeletonBox(
                      width: 34,
                      height: 34,
                      borderRadius: 12,
                      color: innerBone,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SkeletonBox(
                  width: 190,
                  height: 30,
                  borderRadius: 8,
                  color: innerBone,
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: innerBone.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SkeletonBox(width: 72, height: 11, color: innerBone),
                            const SizedBox(height: 8),
                            SkeletonBox(width: 100, height: 16, color: innerBone),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: innerBone.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SkeletonBox(width: 78, height: 11, color: innerBone),
                            const SizedBox(height: 8),
                            SkeletonBox(width: 100, height: 16, color: innerBone),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 2. 2x2 Financial Overview Cards Skeleton
          const Row(
            children: [
              Expanded(child: _StatCardSkeleton()),
              SizedBox(width: 10),
              Expanded(child: _StatCardSkeleton()),
            ],
          ),
          const SizedBox(height: 10),
          const Row(
            children: [
              Expanded(child: _StatCardSkeleton()),
              SizedBox(width: 10),
              Expanded(child: _StatCardSkeleton()),
            ],
          ),
          const SizedBox(height: 14),

          // 3. Income vs Expense Chart Card Skeleton
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(width: 170, height: 16),
                  SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      SkeletonBox(width: 80, height: 12),
                      SkeletonBox(width: 90, height: 12),
                    ],
                  ),
                  SizedBox(height: 8),
                  SkeletonBox(width: double.infinity, height: 10, borderRadius: 6),
                  SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      SkeletonBox(width: 88, height: 12),
                      SkeletonBox(width: 90, height: 12),
                    ],
                  ),
                  SizedBox(height: 8),
                  SkeletonBox(width: double.infinity, height: 10, borderRadius: 6),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 4. Category Donut Chart Card Skeleton
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(width: 210, height: 16),
                  SizedBox(height: 18),
                  Center(
                    child: SkeletonBox(
                      width: 148,
                      height: 148,
                      borderRadius: 74,
                    ),
                  ),
                  SizedBox(height: 16),
                  SkeletonBox(width: double.infinity, height: 12),
                  SizedBox(height: 8),
                  SkeletonBox(width: 220, height: 12),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCardSkeleton extends StatelessWidget {
  const _StatCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            SkeletonBox(width: 42, height: 42, borderRadius: 12),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(width: 58, height: 11),
                  SizedBox(height: 6),
                  SkeletonBox(width: 78, height: 15),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
