import 'package:flutter/material.dart';

class AppException implements Exception {
  final String message;
  final String? code;
  final Object? cause;

  const AppException(this.message, {this.code, this.cause});

  @override
  String toString() => code != null ? '[$code] $message' : message;
}

class ValidationException extends AppException {
  const ValidationException(super.message) : super(code: 'VALIDATION');
}

class DatabaseException extends AppException {
  const DatabaseException(super.message, {super.cause})
      : super(code: 'DATABASE');
}

class SyncException extends AppException {
  const SyncException(super.message, {super.cause}) : super(code: 'SYNC');
}

class ImportException extends AppException {
  const ImportException(super.message, {super.cause}) : super(code: 'IMPORT');
}

class AppColorsExtension extends ThemeExtension<AppColorsExtension> {
  final Color income;
  final Color incomeContainer;
  final Color expense;
  final Color expenseContainer;
  final Color neutralSurface;
  final Color subtleBorder;

  const AppColorsExtension({
    required this.income,
    required this.incomeContainer,
    required this.expense,
    required this.expenseContainer,
    required this.neutralSurface,
    required this.subtleBorder,
  });

  static const light = AppColorsExtension(
    income: Color(0xFF10B981),
    incomeContainer: Color(0xFFECFDF5),
    expense: Color(0xFFEF4444),
    expenseContainer: Color(0xFFFEF2F2),
    neutralSurface: Color(0xFFF5F6FA),
    subtleBorder: Color(0xFFECEEF5),
  );

  static const dark = AppColorsExtension(
    income: Color(0xFF34D399),
    incomeContainer: Color(0xFF12352B),
    expense: Color(0xFFEF4444),
    expenseContainer: Color(0xFF3B191E),
    neutralSurface: Color(0xFF161B22),
    subtleBorder: Color(0xFF26303D),
  );

  @override
  AppColorsExtension copyWith({
    Color? income,
    Color? incomeContainer,
    Color? expense,
    Color? expenseContainer,
    Color? neutralSurface,
    Color? subtleBorder,
  }) {
    return AppColorsExtension(
      income: income ?? this.income,
      incomeContainer: incomeContainer ?? this.incomeContainer,
      expense: expense ?? this.expense,
      expenseContainer: expenseContainer ?? this.expenseContainer,
      neutralSurface: neutralSurface ?? this.neutralSurface,
      subtleBorder: subtleBorder ?? this.subtleBorder,
    );
  }

  @override
  AppColorsExtension lerp(ThemeExtension<AppColorsExtension>? other, double t) {
    if (other is! AppColorsExtension) return this;
    return AppColorsExtension(
      income: Color.lerp(income, other.income, t)!,
      incomeContainer: Color.lerp(incomeContainer, other.incomeContainer, t)!,
      expense: Color.lerp(expense, other.expense, t)!,
      expenseContainer: Color.lerp(expenseContainer, other.expenseContainer, t)!,
      neutralSurface: Color.lerp(neutralSurface, other.neutralSurface, t)!,
      subtleBorder: Color.lerp(subtleBorder, other.subtleBorder, t)!,
    );
  }
}
