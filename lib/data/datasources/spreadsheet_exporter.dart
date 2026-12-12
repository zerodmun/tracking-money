import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_utils.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';

class SpreadsheetExporter {
  SpreadsheetExporter._();

  static const List<String> _headers = [
    'Tanggal',
    'Judul',
    'Kategori',
    'Tipe',
    'Pemasukan (IDR)',
    'Pengeluaran (IDR)',
    'Nominal (Terformat)',
    'Metode Pembayaran',
    'Catatan',
  ];

  static Uint8List exportToCsv({
    required List<TransactionModel> transactions,
    required Map<String, CategoryModel> categoriesById,
    String? reportTitle,
  }) {
    final buffer = StringBuffer();
    // UTF-8 BOM for seamless Excel / Google Sheets opening
    buffer.write('\uFEFF');
    if (reportTitle != null && reportTitle.isNotEmpty) {
      buffer.writeln(_csvRow([reportTitle]));
    }
    buffer.writeln(_csvRow(_headers));

    int totalIncome = 0;
    int totalExpense = 0;

    for (final tx in transactions) {
      if (tx.isIncome) {
        totalIncome += tx.amount;
      } else {
        totalExpense += tx.amount;
      }
      final catName = categoriesById[tx.categoryId]?.name ?? 'Other';
      buffer.writeln(_csvRow([
        AppDateUtils.formatFull(tx.date),
        tx.title,
        catName,
        tx.isIncome ? 'Pemasukan' : 'Pengeluaran',
        tx.isIncome ? tx.amount.toString() : '0',
        tx.isExpense ? tx.amount.toString() : '0',
        CurrencyFormatter.formatIdr(tx.amount),
        tx.paymentMethod ?? '',
        tx.notes ?? '',
      ]));
    }

    // Summary row
    buffer.writeln(_csvRow([
      'TOTAL',
      'Saldo Bersih: ${CurrencyFormatter.formatIdr(totalIncome - totalExpense)}',
      '',
      '',
      totalIncome.toString(),
      totalExpense.toString(),
      CurrencyFormatter.formatIdr(totalIncome - totalExpense),
      '',
      '',
    ]));

    return Uint8List.fromList(utf8.encode(buffer.toString()));
  }

  /// Generates a valid, lightweight OOXML (.xlsx) workbook using `archive`
  /// with zero external Excel library overhead.
  static Uint8List exportToXlsx({
    required List<TransactionModel> transactions,
    required Map<String, CategoryModel> categoriesById,
    String sheetName = 'Laporan Keuangan',
  }) {
    final safeSheetName = sheetName
        .replaceAll(RegExp(r'[\[\]:*?/\\]'), ' ')
        .trim();
    final trimmedName =
        safeSheetName.length > 31 ? safeSheetName.substring(0, 31) : safeSheetName;

    final rows = <List<_XlsxCell>>[];
    rows.add(_headers.map(_XlsxCell.text).toList());

    int totalIncome = 0;
    int totalExpense = 0;

    for (final tx in transactions) {
      if (tx.isIncome) {
        totalIncome += tx.amount;
      } else {
        totalExpense += tx.amount;
      }
      final catName = categoriesById[tx.categoryId]?.name ?? 'Other';
      rows.add([
        _XlsxCell.text(AppDateUtils.formatFull(tx.date)),
        _XlsxCell.text(tx.title),
        _XlsxCell.text(catName),
        _XlsxCell.text(tx.isIncome ? 'Pemasukan' : 'Pengeluaran'),
        _XlsxCell.number(tx.isIncome ? tx.amount : 0),
        _XlsxCell.number(tx.isExpense ? tx.amount : 0),
        _XlsxCell.text(CurrencyFormatter.formatIdr(tx.amount)),
        _XlsxCell.text(tx.paymentMethod ?? ''),
        _XlsxCell.text(tx.notes ?? ''),
      ]);
    }

    rows.add([
      _XlsxCell.text('TOTAL'),
      _XlsxCell.text(
        'Saldo Bersih: ${CurrencyFormatter.formatIdr(totalIncome - totalExpense)}',
      ),
      _XlsxCell.text(''),
      _XlsxCell.text(''),
      _XlsxCell.number(totalIncome),
      _XlsxCell.number(totalExpense),
      _XlsxCell.text(CurrencyFormatter.formatIdr(totalIncome - totalExpense)),
      _XlsxCell.text(''),
      _XlsxCell.text(''),
    ]);

    final sheetXml = _buildWorksheetXml(rows);
    final archive = Archive();

    void addXml(String path, String xml) {
      final bytes = utf8.encode(xml);
      archive.addFile(ArchiveFile(path, bytes.length, bytes));
    }

    addXml('[Content_Types].xml', '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>
  <Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
  <Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>
</Types>''');

    addXml('_rels/.rels', '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>
</Relationships>''');

    addXml('xl/workbook.xml', '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
  <sheets>
    <sheet name="${_xmlEscape(trimmedName.isEmpty ? 'Laporan' : trimmedName)}" sheetId="1" r:id="rId1"/>
  </sheets>
</workbook>''');

    addXml('xl/_rels/workbook.xml.rels', '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>
  <Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>
</Relationships>''');

    addXml('xl/styles.xml', '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
  <fonts count="2">
    <font><sz val="11"/><name val="Calibri"/></font>
    <font><b/><sz val="11"/><name val="Calibri"/></font>
  </fonts>
  <fills count="2">
    <fill><patternFill patternType="none"/></fill>
    <fill><patternFill patternType="gray125"/></fill>
  </fills>
  <borders count="1"><border><left/><right/><top/><bottom/><diagonal/></border></borders>
  <cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>
  <cellXfs count="2">
    <xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>
    <xf numFmtId="0" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1"/>
  </cellXfs>
</styleSheet>''');

    addXml('xl/worksheets/sheet1.xml', sheetXml);

    final encoded = ZipEncoder().encode(archive);
    return Uint8List.fromList(encoded);
  }

  static String _buildWorksheetXml(List<List<_XlsxCell>> rows) {
    final sb = StringBuffer();
    sb.write('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>');
    sb.write('<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">');
    sb.write('<sheetData>');
    for (var r = 0; r < rows.length; r++) {
      final rowIdx = r + 1;
      final isBold = r == 0 || r == rows.length - 1;
      sb.write('<row r="$rowIdx">');
      final row = rows[r];
      for (var c = 0; c < row.length; c++) {
        final cellRef = '${_colLetter(c)}$rowIdx';
        final cell = row[c];
        final styleAttr = isBold ? ' s="1"' : '';
        if (cell.isNumeric) {
          sb.write('<c r="$cellRef"$styleAttr><v>${cell.numericValue}</v></c>');
        } else {
          sb.write(
            '<c r="$cellRef" t="inlineStr"$styleAttr><is><t>${_xmlEscape(cell.textValue)}</t></is></c>',
          );
        }
      }
      sb.write('</row>');
    }
    sb.write('</sheetData></worksheet>');
    return sb.toString();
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

  static String _xmlEscape(String input) {
    return input
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&apos;');
  }

  static String _csvRow(List<String> values) {
    return values.map((v) {
      if (v.contains(',') || v.contains('"') || v.contains('\n') || v.contains('\r')) {
        return '"${v.replaceAll('"', '""')}"';
      }
      return v;
    }).join(',');
  }
}

class _XlsxCell {
  final bool isNumeric;
  final int numericValue;
  final String textValue;

  const _XlsxCell.text(this.textValue)
      : isNumeric = false,
        numericValue = 0;

  const _XlsxCell.number(this.numericValue)
      : isNumeric = true,
        textValue = '';
}
