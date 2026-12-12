import '../database/app_database.dart';
import '../models/import_history_model.dart';

class ImportHistoryRepository {
  final AppDatabase _db;

  ImportHistoryRepository(this._db);

  Future<void> insert(ImportHistoryModel item) async {
    await _db.execute(
      '''
      INSERT INTO import_history (
        id, file_name, sheet_name, file_format, total_rows,
        imported_rows, duplicate_rows, rejected_rows, status,
        error_summary, created_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
      ''',
      [
        item.id,
        item.fileName,
        item.sheetName,
        item.fileFormat,
        item.totalRows,
        item.importedRows,
        item.duplicateRows,
        item.rejectedRows,
        item.status,
        item.errorSummary,
        item.createdAt,
      ],
    );
  }

  Future<List<ImportHistoryModel>> getRecent({int limit = 20}) async {
    final rows = await _db.query(
      'SELECT * FROM import_history ORDER BY created_at DESC LIMIT ?;',
      [limit],
    );
    return rows.map(ImportHistoryModel.fromMap).toList(growable: false);
  }
}
