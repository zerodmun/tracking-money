import 'package:flutter/foundation.dart';
import '../../../core/utils/date_utils.dart';
import '../../../data/datasources/android_file_service.dart';
import '../../../data/datasources/spreadsheet_exporter.dart';
import '../../../data/models/category_model.dart';
import '../../../data/models/transaction_model.dart';
import '../../../data/repositories/category_repository.dart';
import '../../../data/repositories/transaction_repository.dart';
import '../../../domain/entities/financial_report.dart';
import '../../../domain/usecases/report_calculator.dart';

class ReportController extends ChangeNotifier {
  final TransactionRepository _txRepository;
  final CategoryRepository _catRepository;
  final AndroidFileService _fileService;

  ReportPeriodType _periodType = ReportPeriodType.monthly;
  DateTime _anchorDate = DateTime.now();
  DateTime _customStart = AppDateUtils.startOfMonth(DateTime.now());
  DateTime _customEnd = AppDateUtils.endOfDay(DateTime.now());
  TransactionType? _customTypeFilter;
  String? _customCategoryIdFilter;

  FinancialReportSummary? _summary;
  bool _isLoading = false;
  String? _error;

  ReportController(
    this._txRepository,
    this._catRepository,
    this._fileService,
  );

  ReportPeriodType get periodType => _periodType;
  DateTime get anchorDate => _anchorDate;
  DateTime get customStart => _customStart;
  DateTime get customEnd => _customEnd;
  TransactionType? get customTypeFilter => _customTypeFilter;
  String? get customCategoryIdFilter => _customCategoryIdFilter;
  FinancialReportSummary? get summary => _summary;
  bool get isLoading => _isLoading;
  String? get error => _error;

  (DateTime start, DateTime end) get activeRange {
    switch (_periodType) {
      case ReportPeriodType.daily:
        return (
          AppDateUtils.startOfDay(_anchorDate),
          AppDateUtils.endOfDay(_anchorDate),
        );
      case ReportPeriodType.weekly:
        return (
          AppDateUtils.startOfWeekMonday(_anchorDate),
          AppDateUtils.endOfWeekSunday(_anchorDate),
        );
      case ReportPeriodType.monthly:
        return (
          AppDateUtils.startOfMonth(_anchorDate),
          AppDateUtils.endOfMonth(_anchorDate),
        );
      case ReportPeriodType.yearly:
        return (
          AppDateUtils.startOfYear(_anchorDate),
          AppDateUtils.endOfYear(_anchorDate),
        );
      case ReportPeriodType.custom:
        return (
          AppDateUtils.startOfDay(_customStart),
          AppDateUtils.endOfDay(_customEnd),
        );
    }
  }

  Future<void> setPeriodType(ReportPeriodType type) async {
    _periodType = type;
    await loadReport();
  }

  Future<void> stepPeriod(int delta) async {
    switch (_periodType) {
      case ReportPeriodType.daily:
        _anchorDate = _anchorDate.add(Duration(days: delta));
        break;
      case ReportPeriodType.weekly:
        _anchorDate = _anchorDate.add(Duration(days: delta * 7));
        break;
      case ReportPeriodType.monthly:
        _anchorDate = DateTime(_anchorDate.year, _anchorDate.month + delta, 1);
        break;
      case ReportPeriodType.yearly:
        _anchorDate = DateTime(_anchorDate.year + delta, 1, 1);
        break;
      case ReportPeriodType.custom:
        return;
    }
    await loadReport();
  }

  Future<void> setCustomFilters({
    DateTime? start,
    DateTime? end,
    TransactionType? type,
    bool clearType = false,
    String? categoryId,
    bool clearCategory = false,
  }) async {
    if (start != null) _customStart = start;
    if (end != null) _customEnd = end;
    if (_customEnd.isBefore(_customStart)) {
      _customEnd = _customStart;
    }
    _customTypeFilter = clearType ? null : (type ?? _customTypeFilter);
    _customCategoryIdFilter =
        clearCategory ? null : (categoryId ?? _customCategoryIdFilter);
    await loadReport();
  }

  Future<void> loadReport() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final (start, end) = activeRange;
      final categories = await _catRepository.getAll();
      final catById = <String, CategoryModel>{
        for (final c in categories) c.id: c,
      };

      final transactions = await _txRepository.getByDateRange(
        start: start,
        end: end,
        type: _periodType == ReportPeriodType.custom ? _customTypeFilter : null,
        categoryId: _periodType == ReportPeriodType.custom
            ? _customCategoryIdFilter
            : null,
      );

      List<TransactionModel>? prevTransactions;
      if (_periodType == ReportPeriodType.monthly) {
        final prevAnchor = DateTime(_anchorDate.year, _anchorDate.month - 1, 1);
        prevTransactions = await _txRepository.getByDateRange(
          start: AppDateUtils.startOfMonth(prevAnchor),
          end: AppDateUtils.endOfMonth(prevAnchor),
        );
      }

      _summary = ReportCalculator.calculate(
        periodType: _periodType,
        startDate: start,
        endDate: end,
        transactions: transactions,
        categoriesById: catById,
        previousPeriodTransactions: prevTransactions,
      );
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> exportCurrentReport({
    required String format, // 'xlsx' | 'csv'
    required bool saveToDevice,
    bool exportAllTransactions = false,
  }) async {
    final categories = await _catRepository.getAll();
    final catById = {for (final c in categories) c.id: c};
    final txs = exportAllTransactions
        ? await _txRepository.getAllActive()
        : (_summary?.transactions ?? const <TransactionModel>[]);

    final stamp = DateTime.now().millisecondsSinceEpoch;
    final prefix = exportAllTransactions
        ? 'tracking_money_semua_transaksi'
        : 'tracking_money_laporan_${_periodType.name}';

    final isXlsx = format == 'xlsx';
    final fileName = '${prefix}_$stamp.${isXlsx ? 'xlsx' : 'csv'}';
    final mimeType = isXlsx
        ? 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
        : 'text/csv';

    final bytes = isXlsx
        ? SpreadsheetExporter.exportToXlsx(
            transactions: txs,
            categoriesById: catById,
            sheetName: exportAllTransactions
                ? 'Semua Transaksi'
                : 'Laporan ${_periodType.name}',
          )
        : SpreadsheetExporter.exportToCsv(
            transactions: txs,
            categoriesById: catById,
            reportTitle: exportAllTransactions
                ? 'Tracking Money - Semua Transaksi'
                : 'Tracking Money - Laporan ${_periodType.name}',
          );

    if (saveToDevice) {
      return _fileService.saveFileToUserLocation(
        fileName: fileName,
        mimeType: mimeType,
        bytes: bytes,
      );
    }
    return _fileService.shareFile(
      fileName: fileName,
      mimeType: mimeType,
      bytes: bytes,
    );
  }
}
