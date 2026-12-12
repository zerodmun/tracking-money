import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:xml/xml.dart';
import '../../core/errors/app_exception.dart';
import '../../domain/entities/import_models.dart';

class SpreadsheetParser {
  SpreadsheetParser._();

  static SpreadsheetWorkbook parse({
    required String fileName,
    required Uint8List bytes,
  }) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.xlsx')) {
      return _parseXlsx(fileName, bytes);
    }
    if (lower.endsWith('.csv') || lower.endsWith('.txt')) {
      return _parseCsv(fileName, bytes);
    }
    // Fallback: inspect ZIP magic bytes (PK\x03\x04) for XLSX
    if (bytes.length >= 4 &&
        bytes[0] == 0x50 &&
        bytes[1] == 0x4B &&
        bytes[2] == 0x03 &&
        bytes[3] == 0x04) {
      return _parseXlsx(fileName, bytes);
    }
    throw const ImportException(
      'Format file tidak didukung. Gunakan file .xlsx atau .csv (termasuk hasil ekspor Google Sheets).',
    );
  }

  static SpreadsheetWorkbook _parseCsv(String fileName, Uint8List bytes) {
    var content = utf8.decode(bytes, allowMalformed: true);
    if (content.startsWith('\uFEFF')) {
      content = content.substring(1);
    }
    if (content.trim().isEmpty) {
      throw const ImportException('File CSV kosong.');
    }

    final firstLineEnd = content.indexOf('\n');
    final firstLine =
        firstLineEnd == -1 ? content : content.substring(0, firstLineEnd);
    final commaCount = ','.allMatches(firstLine).length;
    final semicolonCount = ';'.allMatches(firstLine).length;
    final delimiter = semicolonCount > commaCount ? ';' : ',';

    final allRows = _parseCsvRows(content, delimiter);
    if (allRows.isEmpty) {
      throw const ImportException('Tidak ditemukan baris data di file CSV.');
    }

    final maxCol = allRows.fold<int>(
      0,
      (m, r) => r.length > m ? r.length : m,
    );
    final padded = allRows
        .map((r) => r.length < maxCol
            ? [...r, ...List.filled(maxCol - r.length, '')]
            : r)
        .toList(growable: false);
    final headerIdx = detectHeaderRowIndex(padded);

    return SpreadsheetWorkbook(
      fileName: fileName,
      format: 'csv',
      sheets: [
        SpreadsheetSheet(
          name: 'CSV Data',
          rawRows: padded,
          headerRowIndex: headerIdx,
        ),
      ],
    );
  }

  static List<List<String>> _parseCsvRows(String input, String delimiter) {
    final rows = <List<String>>[];
    var currentRow = <String>[];
    final buffer = StringBuffer();
    var inQuotes = false;

    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      if (inQuotes) {
        if (ch == '"') {
          if (i + 1 < input.length && input[i + 1] == '"') {
            buffer.write('"');
            i++;
          } else {
            inQuotes = false;
          }
        } else {
          buffer.write(ch);
        }
      } else {
        if (ch == '"') {
          inQuotes = true;
        } else if (ch == delimiter) {
          currentRow.add(buffer.toString());
          buffer.clear();
        } else if (ch == '\r') {
          // Handle CRLF
          if (i + 1 < input.length && input[i + 1] == '\n') {
            i++;
          }
          currentRow.add(buffer.toString());
          buffer.clear();
          rows.add(currentRow);
          currentRow = <String>[];
        } else if (ch == '\n') {
          currentRow.add(buffer.toString());
          buffer.clear();
          rows.add(currentRow);
          currentRow = <String>[];
        } else {
          buffer.write(ch);
        }
      }
    }

    if (buffer.isNotEmpty || currentRow.isNotEmpty) {
      currentRow.add(buffer.toString());
      rows.add(currentRow);
    }

    return rows;
  }

  static SpreadsheetWorkbook _parseXlsx(String fileName, Uint8List bytes) {
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes);
    } catch (e) {
      throw ImportException('File XLSX rusak atau tidak valid.', cause: e);
    }

    final fileMap = <String, ArchiveFile>{};
    for (final file in archive.files) {
      if (file.isFile) {
        fileMap[file.name] = file;
      }
    }

    // 1. Parse sharedStrings.xml if present
    final sharedStrings = <String>[];
    final sharedStringsFile = fileMap['xl/sharedStrings.xml'];
    if (sharedStringsFile != null) {
      final xmlDoc = XmlDocument.parse(
        utf8.decode(sharedStringsFile.content as List<int>, allowMalformed: true),
      );
      for (final si in xmlDoc.findAllElements('si')) {
        final buffer = StringBuffer();
        for (final t in si.findAllElements('t')) {
          buffer.write(t.innerText);
        }
        sharedStrings.add(buffer.toString());
      }
    }

    // 2. Map relationship IDs (rId -> target path)
    final relTargets = <String, String>{};
    final relsFile = fileMap['xl/_rels/workbook.xml.rels'];
    if (relsFile != null) {
      final relsDoc = XmlDocument.parse(
        utf8.decode(relsFile.content as List<int>, allowMalformed: true),
      );
      for (final rel in relsDoc.findAllElements('Relationship')) {
        final id = rel.getAttribute('Id');
        final target = rel.getAttribute('Target');
        if (id != null && target != null) {
          final normalized = target.startsWith('/')
              ? target.substring(1)
              : (target.startsWith('xl/') ? target : 'xl/$target');
          relTargets[id] = normalized;
        }
      }
    }

    // 3. Parse workbook.xml to get sheet names and paths
    final sheetDefs = <(String name, String path)>[];
    final workbookFile = fileMap['xl/workbook.xml'];
    if (workbookFile != null) {
      final wbDoc = XmlDocument.parse(
        utf8.decode(workbookFile.content as List<int>, allowMalformed: true),
      );
      var idx = 1;
      for (final sheetEl in wbDoc.findAllElements('sheet')) {
        final name = sheetEl.getAttribute('name') ?? 'Sheet $idx';
        String? rId;
        for (final attr in sheetEl.attributes) {
          if (attr.name.local == 'id') {
            rId = attr.value;
            break;
          }
        }
        final path = (rId != null ? relTargets[rId] : null) ??
            'xl/worksheets/sheet$idx.xml';
        sheetDefs.add((name, path));
        idx++;
      }
    }

    if (sheetDefs.isEmpty) {
      // Fallback: find any xl/worksheets/sheet*.xml
      final fallbackPaths = fileMap.keys
          .where((k) => k.startsWith('xl/worksheets/sheet') && k.endsWith('.xml'))
          .toList()
        ..sort();
      for (var i = 0; i < fallbackPaths.length; i++) {
        sheetDefs.add(('Sheet ${i + 1}', fallbackPaths[i]));
      }
    }

    final sheets = <SpreadsheetSheet>[];
    for (final (name, path) in sheetDefs) {
      final sheetFile = fileMap[path];
      if (sheetFile == null) continue;
      final parsedSheet = _parseWorksheetXml(
        name: name,
        xmlContent: utf8.decode(
          sheetFile.content as List<int>,
          allowMalformed: true,
        ),
        sharedStrings: sharedStrings,
      );
      if (parsedSheet != null) {
        sheets.add(parsedSheet);
      }
    }

    if (sheets.isEmpty) {
      throw const ImportException(
        'Tidak ditemukan worksheet yang berisi data di file XLSX.',
      );
    }

    return SpreadsheetWorkbook(
      fileName: fileName,
      format: 'xlsx',
      sheets: sheets,
    );
  }

  static SpreadsheetSheet? _parseWorksheetXml({
    required String name,
    required String xmlContent,
    required List<String> sharedStrings,
  }) {
    final doc = XmlDocument.parse(xmlContent);
    final rawRows = <List<String>>[];
    int maxCol = 0;

    for (final rowEl in doc.findAllElements('row')) {
      final rowCells = <int, String>{};
      var fallbackCol = 0;
      for (final cellEl in rowEl.findElements('c')) {
        final ref = cellEl.getAttribute('r');
        final colIndex = ref != null ? _columnRefToIndex(ref) : fallbackCol;
        fallbackCol = colIndex + 1;
        if (colIndex + 1 > maxCol) maxCol = colIndex + 1;

        final cellType = cellEl.getAttribute('t');
        String value = '';
        if (cellType == 's') {
          final vEl = cellEl.getElement('v');
          final ssIdx = int.tryParse(vEl?.innerText.trim() ?? '');
          if (ssIdx != null && ssIdx >= 0 && ssIdx < sharedStrings.length) {
            value = sharedStrings[ssIdx];
          }
        } else if (cellType == 'inlineStr') {
          final isEl = cellEl.getElement('is');
          if (isEl != null) {
            value = isEl.findAllElements('t').map((t) => t.innerText).join();
          }
        } else {
          final vEl = cellEl.getElement('v');
          value = vEl?.innerText ?? '';
        }
        rowCells[colIndex] = value;
      }

      if (rowCells.isEmpty) continue;
      final normalizedRow = List<String>.generate(
        maxCol,
        (i) => rowCells[i] ?? '',
      );
      rawRows.add(normalizedRow);
    }

    if (rawRows.isEmpty) return null;

    // Pad all rows to maxCol
    final padded = rawRows
        .map((r) => r.length < maxCol
            ? [...r, ...List.filled(maxCol - r.length, '')]
            : r)
        .toList(growable: false);

    final headerIdx = detectHeaderRowIndex(padded);

    return SpreadsheetSheet(
      name: name,
      rawRows: padded,
      headerRowIndex: headerIdx,
    );
  }

  /// Scans the first 10 rows to find the most likely header row
  /// (handles Google Sheets title banners or empty leading rows).
  static int detectHeaderRowIndex(List<List<String>> rows) {
    if (rows.isEmpty) return 0;
    const headerHints = [
      'tanggal', 'tgl', 'date', 'waktu',
      'keterangan', 'ket', 'deskripsi', 'description', 'keperluan', 'uraian',
      'transaksi', 'judul', 'title', 'nama', 'item', 'rincian',
      'kategori', 'category', 'pos',
      'pemasukan', 'masuk', 'income', 'uang masuk', 'cash in', 'kredit',
      'pengeluaran', 'keluar', 'expense', 'uang keluar', 'cash out', 'debit',
      'nominal', 'jumlah', 'amount', 'total', 'harga', 'nilai', 'biaya',
      'tipe', 'jenis', 'type', 'catatan', 'notes', 'note', 'saldo',
    ];

    int bestIndex = 0;
    int bestScore = -1;
    final scanLimit = rows.length < 10 ? rows.length : 10;

    for (var i = 0; i < scanLimit; i++) {
      final row = rows[i];
      int nonEmpty = 0;
      int keywordHits = 0;
      for (final cell in row) {
        final v = cell.trim().toLowerCase();
        if (v.isEmpty) continue;
        nonEmpty++;
        for (final hint in headerHints) {
          if (v == hint || v.contains(hint)) {
            keywordHits++;
            break;
          }
        }
      }
      if (nonEmpty == 0) continue;
      // Strongly prefer rows with >=2 keyword hits, otherwise widest text row
      final score = (keywordHits * 10) + (nonEmpty >= 2 ? nonEmpty : 0);
      if (score > bestScore) {
        bestScore = score;
        bestIndex = i;
      }
    }
    return bestIndex;
  }

  /// Converts an Excel cell reference like "A1", "C5", "AA12" to 0-based column index.
  static int _columnRefToIndex(String ref) {
    var col = 0;
    for (var i = 0; i < ref.length; i++) {
      final code = ref.codeUnitAt(i);
      if (code >= 65 && code <= 90) {
        col = col * 26 + (code - 64);
      } else if (code >= 97 && code <= 122) {
        col = col * 26 + (code - 96);
      } else {
        break;
      }
    }
    return col > 0 ? col - 1 : 0;
  }
}
