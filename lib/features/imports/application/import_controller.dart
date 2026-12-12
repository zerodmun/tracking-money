import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../../../data/datasources/android_file_service.dart';
import '../../../data/datasources/spreadsheet_parser.dart';
import '../../../data/models/import_history_model.dart';
import '../../../data/repositories/category_repository.dart';
import '../../../data/repositories/import_history_repository.dart';
import '../../../data/repositories/transaction_repository.dart';
import '../../../domain/entities/import_models.dart';
import '../../../domain/usecases/spreadsheet_validator.dart';

class ImportController extends ChangeNotifier {
  final AndroidFileService _fileService;
  final TransactionRepository _txRepository;
  final CategoryRepository _catRepository;
  final ImportHistoryRepository _historyRepository;
  static const _uuid = Uuid();

  SpreadsheetWorkbook? _workbook;
  int _selectedSheetIndex = 0;
  ColumnMapping _mapping = const ColumnMapping();
  ImportValidationSummary? _validationSummary;
  List<ImportHistoryModel> _history = const [];
  bool _isBusy = false;
  String? _error;

  ImportController(
    this._fileService,
    this._txRepository,
    this._catRepository,
    this._historyRepository,
  );

  SpreadsheetWorkbook? get workbook => _workbook;
  int get selectedSheetIndex => _selectedSheetIndex;
  SpreadsheetSheet? get activeSheet {
    if (_workbook == null || _workbook!.sheets.isEmpty) return null;
    return _workbook!.sheets[_selectedSheetIndex.clamp(0, _workbook!.sheets.length - 1)];
  }

  ColumnMapping get mapping => _mapping;
  ImportValidationSummary? get validationSummary => _validationSummary;
  List<ImportHistoryModel> get history => _history;
  bool get isBusy => _isBusy;
  String? get error => _error;

  Future<void> loadHistory() async {
    _history = await _historyRepository.getRecent();
    notifyListeners();
  }

  Future<bool> pickAndParseFile() async {
    _isBusy = true;
    _error = null;
    notifyListeners();
    try {
      final picked = await _fileService.pickSpreadsheet();
      if (picked == null) {
        _isBusy = false;
        notifyListeners();
        return false;
      }
      loadFromBytes(fileName: picked.name, bytes: picked.bytes);
      return true;
    } catch (e) {
      _error = e.toString();
      _isBusy = false;
      notifyListeners();
      return false;
    }
  }

  void loadFromBytes({required String fileName, required Uint8List bytes}) {
    _error = null;
    try {
      final wb = SpreadsheetParser.parse(fileName: fileName, bytes: bytes);
      _workbook = wb;
      _selectedSheetIndex = 0;
      _validationSummary = null;
      _mapping = wb.sheets.isNotEmpty
          ? SpreadsheetValidator.guessMapping(wb.sheets.first.headers)
          : const ColumnMapping();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  void selectSheet(int index) {
    if (_workbook == null || index < 0 || index >= _workbook!.sheets.length) {
      return;
    }
    _selectedSheetIndex = index;
    _validationSummary = null;
    _mapping = SpreadsheetValidator.guessMapping(_workbook!.sheets[index].headers);
    notifyListeners();
  }

  void setHeaderRowIndex(int headerRowIndex) {
    final wb = _workbook;
    final sheet = activeSheet;
    if (wb == null || sheet == null) return;
    final updatedSheet = sheet.copyWithHeaderRow(headerRowIndex);
    final updatedSheets = List<SpreadsheetSheet>.from(wb.sheets);
    updatedSheets[_selectedSheetIndex] = updatedSheet;
    _workbook = SpreadsheetWorkbook(
      fileName: wb.fileName,
      format: wb.format,
      sheets: updatedSheets,
    );
    _validationSummary = null;
    _mapping = SpreadsheetValidator.guessMapping(updatedSheet.headers);
    notifyListeners();
  }

  void updateMapping(ColumnMapping newMapping) {
    _mapping = newMapping;
    _validationSummary = null;
    notifyListeners();
  }

  Future<void> validateActiveSheet({String? userId}) async {
    final sheet = activeSheet;
    if (sheet == null) return;
    _isBusy = true;
    _error = null;
    notifyListeners();
    try {
      final categories = await _catRepository.getAll();
      final fingerprints = await _txRepository.getExistingFingerprints();
      _validationSummary = SpreadsheetValidator.validateSheet(
        sheet: sheet,
        mapping: _mapping,
        availableCategories: categories,
        existingFingerprints: fingerprints,
        userId: userId,
      );
    } catch (e) {
      _error = e.toString();
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<ImportHistoryModel?> commitValidatedImport() async {
    final wb = _workbook;
    final sheet = activeSheet;
    final summary = _validationSummary;
    if (wb == null || sheet == null || summary == null) return null;

    _isBusy = true;
    _error = null;
    notifyListeners();

    final now = DateTime.now().millisecondsSinceEpoch;
    final validTxs = summary.validRows
        .map((r) => r.transaction!)
        .toList(growable: false);

    try {
      if (validTxs.isNotEmpty) {
        await _txRepository.insertBatch(validTxs);
      }

      final rejectedReasons = summary.rejectedRows
          .take(10)
          .map((r) => 'Baris ${r.rowNumber}: ${r.reason}')
          .join('\n');

      final record = ImportHistoryModel(
        id: _uuid.v4(),
        fileName: wb.fileName,
        sheetName: sheet.name,
        fileFormat: wb.format,
        totalRows: summary.rows.length,
        importedRows: validTxs.length,
        duplicateRows: summary.duplicateRows.length,
        rejectedRows: summary.rejectedRows.length,
        status: summary.rejectedRows.isEmpty
            ? 'completed'
            : (validTxs.isNotEmpty ? 'partial' : 'failed'),
        errorSummary: rejectedReasons.isEmpty ? null : rejectedReasons,
        createdAt: now,
      );

      await _historyRepository.insert(record);
      await loadHistory();
      _isBusy = false;
      notifyListeners();
      return record;
    } catch (e) {
      final failed = ImportHistoryModel(
        id: _uuid.v4(),
        fileName: wb.fileName,
        sheetName: sheet.name,
        fileFormat: wb.format,
        totalRows: summary.rows.length,
        importedRows: 0,
        duplicateRows: summary.duplicateRows.length,
        rejectedRows: summary.rejectedRows.length,
        status: 'failed',
        errorSummary: e.toString(),
        createdAt: now,
      );
      await _historyRepository.insert(failed);
      await loadHistory();
      _error = e.toString();
      _isBusy = false;
      notifyListeners();
      return null;
    }
  }

  void resetWizard() {
    _workbook = null;
    _selectedSheetIndex = 0;
    _mapping = const ColumnMapping();
    _validationSummary = null;
    _error = null;
    notifyListeners();
  }
}
