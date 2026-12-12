import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:uuid/uuid.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_utils.dart';
import '../../data/models/category_model.dart';
import '../../data/models/transaction_model.dart';
import '../entities/import_models.dart';

class SpreadsheetValidator {
  SpreadsheetValidator._();
  static const _uuid = Uuid();

  /// Suggests initial column mapping by matching common Indonesian & English headers.
  static ColumnMapping guessMapping(List<String> headers) {
    int? findMatch(List<String> keywords) {
      for (var i = 0; i < headers.length; i++) {
        final h = headers[i].trim().toLowerCase();
        if (h.isEmpty) continue;
        for (final kw in keywords) {
          if (h == kw || h.contains(kw)) return i;
        }
      }
      return null;
    }

    return ColumnMapping(
      dateColumn: findMatch(['tanggal', 'tgl', 'date', 'waktu', 'hari']),
      descriptionColumn: findMatch([
        'keterangan',
        'ket',
        'deskripsi',
        'description',
        'keperluan',
        'rincian',
        'aktivitas',
        'judul',
        'title',
        'uraian',
        'transaksi',
        'nama',
        'item',
        'belanja',
      ]),
      categoryColumn: findMatch(['kategori', 'category', 'pos', 'sumber']),
      incomeColumn: findMatch([
        'pemasukan',
        'uang masuk',
        'dana masuk',
        'cash in',
        'masuk',
        'income',
        'pendapatan',
        'kredit',
      ]),
      expenseColumn: findMatch([
        'pengeluaran',
        'uang keluar',
        'dana keluar',
        'cash out',
        'keluar',
        'expense',
        'biaya',
        'debit',
      ]),
      amountColumn: findMatch([
        'nominal',
        'jumlah',
        'amount',
        'total',
        'harga',
        'nilai',
        'rp',
      ]),
      typeColumn: findMatch(['tipe', 'jenis', 'type', 'arus']),
      notesColumn: findMatch(['catatan', 'notes', 'note', 'memo', 'info']),
    );
  }

  /// Generates a deterministic SHA-256 fingerprint for duplicate import detection.
  /// Incorporates date (yyyy-MM-dd), type, integer amount, normalized title,
  /// normalized category, and within-sheet occurrence index so legitimate
  /// same-day identical purchases in the same sheet are preserved while
  /// re-importing the same file is reliably detected as duplicate.
  static String generateFingerprint({
    required DateTime date,
    required TransactionType type,
    required int amount,
    required String title,
    required String categoryId,
    required int occurrenceIndex,
  }) {
    final dateKey =
        '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    final normalizedTitle =
        title.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    final payload =
        '$dateKey|${type.value}|$amount|$normalizedTitle|$categoryId|$occurrenceIndex';
    return sha256.convert(utf8.encode(payload)).toString();
  }

  static ImportValidationSummary validateSheet({
    required SpreadsheetSheet sheet,
    required ColumnMapping mapping,
    required List<CategoryModel> availableCategories,
    required Set<String> existingFingerprints,
    String? userId,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final results = <ValidatedImportRow>[];
    final occurrenceCounter = <String, int>{};

    for (var i = 0; i < sheet.rows.length; i++) {
      final row = sheet.rows[i];
      final rowNum = i + 2; // 1-based Excel row number (header is row 1)

      // Skip completely blank trailing rows
      if (row.every((cell) => cell.trim().isEmpty)) {
        continue;
      }

      String cellAt(int? index) {
        if (index == null || index < 0 || index >= row.length) return '';
        return row[index].trim();
      }

      final rawDate = cellAt(mapping.dateColumn);
      final rawDesc = cellAt(mapping.descriptionColumn);
      final rawCat = cellAt(mapping.categoryColumn);
      final rawNotes = cellAt(mapping.notesColumn);

      // 1. Validate Date
      if (rawDate.isEmpty) {
        results.add(ValidatedImportRow(
          rowNumber: rowNum,
          status: ImportRowStatus.rejected,
          reason: 'Tanggal kosong',
          rawDate: rawDate,
          rawDescription: rawDesc,
          rawCategory: rawCat,
        ));
        continue;
      }
      final parsedDate = AppDateUtils.parseFlexibleDate(rawDate);
      if (parsedDate == null) {
        results.add(ValidatedImportRow(
          rowNumber: rowNum,
          status: ImportRowStatus.rejected,
          reason: 'Format tanggal tidak valid: "$rawDate"',
          rawDate: rawDate,
          rawDescription: rawDesc,
          rawCategory: rawCat,
        ));
        continue;
      }

      // 2. Validate Description
      if (rawDesc.isEmpty) {
        results.add(ValidatedImportRow(
          rowNumber: rowNum,
          status: ImportRowStatus.rejected,
          reason: 'Deskripsi / keterangan kosong',
          rawDate: rawDate,
          rawDescription: rawDesc,
          rawCategory: rawCat,
        ));
        continue;
      }

      // 3. Validate Amount & Transaction Type
      TransactionType? resolvedType;
      int? resolvedAmount;
      String rawAmountDisplay = '';

      if (mapping.incomeColumn != null || mapping.expenseColumn != null) {
        final rawInc = cellAt(mapping.incomeColumn);
        final rawExp = cellAt(mapping.expenseColumn);
        final parsedInc = rawInc.isEmpty ? 0 : CurrencyFormatter.parseIdrString(rawInc);
        final parsedExp = rawExp.isEmpty ? 0 : CurrencyFormatter.parseIdrString(rawExp);

        if (parsedInc == null || parsedExp == null) {
          results.add(ValidatedImportRow(
            rowNumber: rowNum,
            status: ImportRowStatus.rejected,
            reason: 'Nominal pemasukan/pengeluaran tidak valid',
            rawDate: rawDate,
            rawDescription: rawDesc,
            rawCategory: rawCat,
            rawAmount: '$rawInc / $rawExp',
          ));
          continue;
        }
        if (parsedInc > 0 && parsedExp > 0) {
          results.add(ValidatedImportRow(
            rowNumber: rowNum,
            status: ImportRowStatus.rejected,
            reason: 'Baris memiliki nilai pemasukan dan pengeluaran sekaligus',
            rawDate: rawDate,
            rawDescription: rawDesc,
            rawCategory: rawCat,
            rawAmount: '$rawInc / $rawExp',
          ));
          continue;
        }
        if (parsedInc > 0) {
          resolvedType = TransactionType.income;
          resolvedAmount = parsedInc;
          rawAmountDisplay = rawInc;
        } else if (parsedExp > 0) {
          resolvedType = TransactionType.expense;
          resolvedAmount = parsedExp;
          rawAmountDisplay = rawExp;
        }
      }

      // Fallback to single Amount + Type columns
      if (resolvedAmount == null && mapping.amountColumn != null) {
        final rawAmt = cellAt(mapping.amountColumn);
        rawAmountDisplay = rawAmt;
        final parsed = CurrencyFormatter.parseIdrString(rawAmt);
        if (parsed == null || parsed == 0) {
          results.add(ValidatedImportRow(
            rowNumber: rowNum,
            status: ImportRowStatus.rejected,
            reason: 'Nominal tidak valid atau nol: "$rawAmt"',
            rawDate: rawDate,
            rawDescription: rawDesc,
            rawCategory: rawCat,
            rawAmount: rawAmt,
          ));
          continue;
        }

        if (mapping.typeColumn != null) {
          final rawType = cellAt(mapping.typeColumn).toLowerCase();
          resolvedType = _parseType(rawType);
          if (resolvedType == null) {
            results.add(ValidatedImportRow(
              rowNumber: rowNum,
              status: ImportRowStatus.rejected,
              reason: 'Tipe transaksi tidak dikenal: "$rawType"',
              rawDate: rawDate,
              rawDescription: rawDesc,
              rawCategory: rawCat,
              rawAmount: rawAmt,
            ));
            continue;
          }
          if (parsed < 0) {
            results.add(ValidatedImportRow(
              rowNumber: rowNum,
              status: ImportRowStatus.rejected,
              reason: 'Nominal tidak boleh negatif: "$rawAmt"',
              rawDate: rawDate,
              rawDescription: rawDesc,
              rawCategory: rawCat,
              rawAmount: rawAmt,
            ));
            continue;
          }
          resolvedAmount = parsed;
        } else {
          // Infer type from sign if no explicit type column
          if (parsed < 0) {
            resolvedType = TransactionType.expense;
            resolvedAmount = parsed.abs();
          } else {
            resolvedType = TransactionType.expense;
            resolvedAmount = parsed;
          }
        }
      }

      if (resolvedAmount == null || resolvedAmount <= 0 || resolvedType == null) {
        results.add(ValidatedImportRow(
          rowNumber: rowNum,
          status: ImportRowStatus.rejected,
          reason: 'Nominal kosong, nol, atau negatif',
          rawDate: rawDate,
          rawDescription: rawDesc,
          rawCategory: rawCat,
          rawAmount: rawAmountDisplay,
        ));
        continue;
      }

      // 4. Match Category (fallback to Other of matching type)
      final categoryId = _resolveCategoryId(
        rawCategoryName: rawCat,
        type: resolvedType,
        categories: availableCategories,
      );

      // 5. Duplicate Detection via deterministic fingerprint
      final baseKey =
          '${parsedDate.year}-${parsedDate.month}-${parsedDate.day}|${resolvedType.value}|$resolvedAmount|${rawDesc.toLowerCase()}|$categoryId';
      final occurrence = occurrenceCounter[baseKey] ?? 0;
      occurrenceCounter[baseKey] = occurrence + 1;

      final fingerprint = generateFingerprint(
        date: parsedDate,
        type: resolvedType,
        amount: resolvedAmount,
        title: rawDesc,
        categoryId: categoryId,
        occurrenceIndex: occurrence,
      );

      if (existingFingerprints.contains(fingerprint)) {
        results.add(ValidatedImportRow(
          rowNumber: rowNum,
          status: ImportRowStatus.duplicate,
          reason: 'Sudah pernah diimpor (duplikat terdeteksi)',
          rawDate: rawDate,
          rawDescription: rawDesc,
          rawCategory: rawCat,
          rawAmount: rawAmountDisplay,
        ));
        continue;
      }

      final tx = TransactionModel(
        id: _uuid.v4(),
        userId: userId,
        title: rawDesc,
        description: rawDesc,
        amount: resolvedAmount,
        type: resolvedType,
        categoryId: categoryId,
        transactionDate: parsedDate.millisecondsSinceEpoch,
        notes: rawNotes.isEmpty ? null : rawNotes,
        importFingerprint: fingerprint,
        version: 1,
        createdAt: now,
        updatedAt: now,
        syncStatus: userId != null ? SyncStatus.pending : SyncStatus.local,
      );

      results.add(ValidatedImportRow(
        rowNumber: rowNum,
        status: ImportRowStatus.valid,
        transaction: tx,
        rawDate: rawDate,
        rawDescription: rawDesc,
        rawCategory: rawCat,
        rawAmount: rawAmountDisplay,
      ));
    }

    return ImportValidationSummary(
      sheetName: sheet.name,
      rows: results,
    );
  }

  static TransactionType? _parseType(String raw) {
    if (raw.isEmpty) return null;
    const incomeWords = [
      'income',
      'pemasukan',
      'masuk',
      'kredit',
      'in',
      'pendapatan',
    ];
    const expenseWords = [
      'expense',
      'pengeluaran',
      'keluar',
      'debit',
      'out',
      'biaya',
      'belanja',
    ];
    if (incomeWords.contains(raw)) return TransactionType.income;
    if (expenseWords.contains(raw)) return TransactionType.expense;
    return null;
  }

  static String _resolveCategoryId({
    required String rawCategoryName,
    required TransactionType type,
    required List<CategoryModel> categories,
  }) {
    final matchingType = categories.where((c) => c.type == type && !c.isDeleted).toList();
    if (rawCategoryName.isNotEmpty) {
      final needle = rawCategoryName.trim().toLowerCase();
      for (final cat in matchingType) {
        if (cat.name.toLowerCase() == needle) return cat.id;
      }
      for (final cat in matchingType) {
        if (cat.name.toLowerCase().contains(needle) ||
            needle.contains(cat.name.toLowerCase())) {
          return cat.id;
        }
      }
    }
    // Fallback to default category of the matching type
    final fallbackId = type == TransactionType.income
        ? 'inc_pemasukan'
        : 'exp_kebutuhan_pokok';
    final hasFallback = matchingType.any((c) => c.id == fallbackId);
    if (hasFallback) return fallbackId;
    if (matchingType.isNotEmpty) return matchingType.first.id;
    return fallbackId;
  }
}
