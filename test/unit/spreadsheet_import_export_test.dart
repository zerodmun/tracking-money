import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tracking_money/core/constants/default_categories.dart';
import 'package:tracking_money/data/datasources/spreadsheet_exporter.dart';
import 'package:tracking_money/data/datasources/spreadsheet_parser.dart';
import 'package:tracking_money/data/models/transaction_model.dart';
import 'package:tracking_money/domain/usecases/spreadsheet_validator.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  final categories = DefaultCategories.buildInitialCategories(0);
  final categoriesById = {for (final c in categories) c.id: c};

  group('SpreadsheetParser & SpreadsheetValidator', () {
    test('parses CSV, validates rows, rejects invalid rows, and detects duplicates', () {
      const csvText = '''Tanggal,Keterangan,Kategori,Pemasukan,Pengeluaran,Catatan
01/12/2026,Gaji Desember,Salary,10000000,0,Transfer bank
02/12/2026,Makan Siang,Food & Beverage,0,45000,Warteg
,Tanpa Tanggal,Food & Beverage,0,15000,
03/12/2026,,Food & Beverage,0,20000,
04/12/2026,Nominal Nol,Food & Beverage,0,0,
''';
      final workbook = SpreadsheetParser.parse(
        fileName: 'keuangan_desember.csv',
        bytes: Uint8List.fromList(utf8.encode(csvText)),
      );

      expect(workbook.format, 'csv');
      expect(workbook.sheets.length, 1);

      final sheet = workbook.sheets.first;
      final mapping = SpreadsheetValidator.guessMapping(sheet.headers);
      expect(mapping.hasMinimumRequiredColumns, isTrue);

      // First pass: no existing fingerprints
      final firstPass = SpreadsheetValidator.validateSheet(
        sheet: sheet,
        mapping: mapping,
        availableCategories: categories,
        existingFingerprints: {},
      );

      expect(firstPass.validRows.length, 2);
      expect(firstPass.duplicateRows.length, 0);
      expect(firstPass.rejectedRows.length, 3);
      expect(firstPass.validRows[0].transaction!.type, TransactionType.income);
      expect(firstPass.validRows[0].transaction!.amount, 10000000);
      expect(firstPass.validRows[1].transaction!.type, TransactionType.expense);
      expect(firstPass.validRows[1].transaction!.amount, 45000);

      // Second pass: re-importing the same file detects duplicates via fingerprint
      final savedFingerprints = firstPass.validRows
          .map((r) => r.transaction!.importFingerprint!)
          .toSet();
      final secondPass = SpreadsheetValidator.validateSheet(
        sheet: sheet,
        mapping: mapping,
        availableCategories: categories,
        existingFingerprints: savedFingerprints,
      );

      expect(secondPass.validRows.length, 0);
      expect(secondPass.duplicateRows.length, 2);
      expect(secondPass.rejectedRows.length, 3);
    });

    test('exports XLSX and parses it back cleanly (round-trip)', () {
      final txs = [
        TransactionModel(
          id: 'tx-1',
          title: 'Bonus Akhir Tahun',
          amount: 2500000,
          type: TransactionType.income,
          categoryId: 'inc_bonus',
          transactionDate: DateTime(2026, 12, 10).millisecondsSinceEpoch,
          createdAt: 0,
          updatedAt: 0,
        ),
        TransactionModel(
          id: 'tx-2',
          title: 'Belanja Bulanan',
          amount: 425000,
          type: TransactionType.expense,
          categoryId: 'exp_household',
          transactionDate: DateTime(2026, 12, 11).millisecondsSinceEpoch,
          createdAt: 0,
          updatedAt: 0,
        ),
      ];

      final xlsxBytes = SpreadsheetExporter.exportToXlsx(
        transactions: txs,
        categoriesById: categoriesById,
        sheetName: 'Desember 2026',
      );

      final parsed = SpreadsheetParser.parse(
        fileName: 'export.xlsx',
        bytes: xlsxBytes,
      );

      expect(parsed.format, 'xlsx');
      expect(parsed.sheets.length, 1);
      expect(parsed.sheets.first.name, 'Desember 2026');
      // 2 data rows + 1 TOTAL summary row
      expect(parsed.sheets.first.rows.length, 3);
      expect(parsed.sheets.first.rows[0][1], 'Bonus Akhir Tahun');
      expect(parsed.sheets.first.rows[1][1], 'Belanja Bulanan');
    });

    test('auto-detects header row when sheet has title banner and blank rows at top', () {
      const csvWithBanner = '''LAPORAN KEUANGAN BULAN DESEMBER 2026,,,,
,,,,
Tgl,Keperluan,Kategori,Uang Masuk,Uang Keluar
05/12/2026,Gaji,Salary,8000000,0
06/12/2026,Kopi,Food & Beverage,0,35000
''';
      final wb = SpreadsheetParser.parse(
        fileName: 'google_sheets_export.csv',
        bytes: Uint8List.fromList(utf8.encode(csvWithBanner)),
      );
      final sheet = wb.sheets.first;
      expect(sheet.headerRowIndex, 2);
      expect(sheet.headers[0], 'Tgl');
      expect(sheet.rows.length, 2);

      final mapping = SpreadsheetValidator.guessMapping(sheet.headers);
      expect(mapping.hasMinimumRequiredColumns, isTrue);
      expect(mapping.dateColumn, 0);
      expect(mapping.descriptionColumn, 1);
      expect(mapping.incomeColumn, 3);
      expect(mapping.expenseColumn, 4);
    });
  });
}
