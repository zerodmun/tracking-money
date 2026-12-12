import '../../data/models/transaction_model.dart';

class SpreadsheetSheet {
  final String name;
  final List<List<String>> rawRows;
  final int headerRowIndex; // -1 means no header row (all rows are data)

  const SpreadsheetSheet({
    required this.name,
    required this.rawRows,
    this.headerRowIndex = 0,
  });

  List<String> get headers {
    if (rawRows.isEmpty) return const [];
    if (headerRowIndex < 0 || headerRowIndex >= rawRows.length) {
      final colCount = rawRows.first.length;
      return List.generate(colCount, (i) => 'Kolom ${_colLetter(i)}');
    }
    return rawRows[headerRowIndex]
        .map((e) => e.trim())
        .toList(growable: false);
  }

  List<List<String>> get rows {
    if (rawRows.isEmpty) return const [];
    final start = headerRowIndex < 0 ? 0 : headerRowIndex + 1;
    if (start >= rawRows.length) return const [];
    return rawRows.sublist(start);
  }

  /// Returns the first non-empty sample value in column [colIndex] from data rows.
  String sampleValueForColumn(int colIndex) {
    for (final r in rows.take(15)) {
      if (colIndex < r.length && r[colIndex].trim().isNotEmpty) {
        return r[colIndex].trim();
      }
    }
    return '';
  }

  SpreadsheetSheet copyWithHeaderRow(int newHeaderRowIndex) {
    return SpreadsheetSheet(
      name: name,
      rawRows: rawRows,
      headerRowIndex: newHeaderRowIndex,
    );
  }

  static String _colLetter(int index) {
    var col = index + 1;
    final chars = <int>[];
    while (col > 0) {
      final rem = (col - 1) % 26;
      chars.insert(0, 65 + rem);
      col = (col - 1) ~/ 26;
    }
    return String.fromCharCodes(chars);
  }
}

class SpreadsheetWorkbook {
  final String fileName;
  final String format; // 'xlsx' | 'csv'
  final List<SpreadsheetSheet> sheets;

  const SpreadsheetWorkbook({
    required this.fileName,
    required this.format,
    required this.sheets,
  });
}

class ColumnMapping {
  final int? dateColumn;
  final int? descriptionColumn;
  final int? categoryColumn;
  final int? incomeColumn;
  final int? expenseColumn;
  final int? amountColumn;
  final int? typeColumn;
  final int? notesColumn;

  const ColumnMapping({
    this.dateColumn,
    this.descriptionColumn,
    this.categoryColumn,
    this.incomeColumn,
    this.expenseColumn,
    this.amountColumn,
    this.typeColumn,
    this.notesColumn,
  });

  ColumnMapping copyWith({
    int? dateColumn,
    bool clearDate = false,
    int? descriptionColumn,
    bool clearDescription = false,
    int? categoryColumn,
    bool clearCategory = false,
    int? incomeColumn,
    bool clearIncome = false,
    int? expenseColumn,
    bool clearExpense = false,
    int? amountColumn,
    bool clearAmount = false,
    int? typeColumn,
    bool clearType = false,
    int? notesColumn,
    bool clearNotes = false,
  }) {
    return ColumnMapping(
      dateColumn: clearDate ? null : (dateColumn ?? this.dateColumn),
      descriptionColumn: clearDescription
          ? null
          : (descriptionColumn ?? this.descriptionColumn),
      categoryColumn:
          clearCategory ? null : (categoryColumn ?? this.categoryColumn),
      incomeColumn: clearIncome ? null : (incomeColumn ?? this.incomeColumn),
      expenseColumn: clearExpense ? null : (expenseColumn ?? this.expenseColumn),
      amountColumn: clearAmount ? null : (amountColumn ?? this.amountColumn),
      typeColumn: clearType ? null : (typeColumn ?? this.typeColumn),
      notesColumn: clearNotes ? null : (notesColumn ?? this.notesColumn),
    );
  }

  bool get hasMinimumRequiredColumns {
    final hasDate = dateColumn != null;
    final hasDesc = descriptionColumn != null;
    final hasSplitAmounts = incomeColumn != null || expenseColumn != null;
    final hasSingleAmount = amountColumn != null;
    return hasDate && hasDesc && (hasSplitAmounts || hasSingleAmount);
  }
}

enum ImportRowStatus {
  valid,
  duplicate,
  rejected,
}

class ValidatedImportRow {
  final int rowNumber; // 1-based data row (excluding header)
  final ImportRowStatus status;
  final String? reason;
  final TransactionModel? transaction;
  final String? rawDate;
  final String? rawDescription;
  final String? rawCategory;
  final String? rawAmount;

  const ValidatedImportRow({
    required this.rowNumber,
    required this.status,
    this.reason,
    this.transaction,
    this.rawDate,
    this.rawDescription,
    this.rawCategory,
    this.rawAmount,
  });
}

class ImportValidationSummary {
  final String sheetName;
  final List<ValidatedImportRow> rows;

  const ImportValidationSummary({
    required this.sheetName,
    required this.rows,
  });

  List<ValidatedImportRow> get validRows =>
      rows.where((r) => r.status == ImportRowStatus.valid).toList(growable: false);

  List<ValidatedImportRow> get duplicateRows => rows
      .where((r) => r.status == ImportRowStatus.duplicate)
      .toList(growable: false);

  List<ValidatedImportRow> get rejectedRows => rows
      .where((r) => r.status == ImportRowStatus.rejected)
      .toList(growable: false);
}
