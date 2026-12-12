class ImportHistoryModel {
  final String id;
  final String fileName;
  final String? sheetName;
  final String fileFormat; // 'xlsx' | 'csv'
  final int totalRows;
  final int importedRows;
  final int duplicateRows;
  final int rejectedRows;
  final String status; // 'completed' | 'failed' | 'partial'
  final String? errorSummary;
  final int createdAt;

  const ImportHistoryModel({
    required this.id,
    required this.fileName,
    this.sheetName,
    required this.fileFormat,
    required this.totalRows,
    required this.importedRows,
    required this.duplicateRows,
    required this.rejectedRows,
    required this.status,
    this.errorSummary,
    required this.createdAt,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'file_name': fileName,
        'sheet_name': sheetName,
        'file_format': fileFormat,
        'total_rows': totalRows,
        'imported_rows': importedRows,
        'duplicate_rows': duplicateRows,
        'rejected_rows': rejectedRows,
        'status': status,
        'error_summary': errorSummary,
        'created_at': createdAt,
      };

  factory ImportHistoryModel.fromMap(Map<String, Object?> map) {
    return ImportHistoryModel(
      id: map['id'] as String,
      fileName: map['file_name'] as String,
      sheetName: map['sheet_name'] as String?,
      fileFormat: map['file_format'] as String,
      totalRows: (map['total_rows'] as num).toInt(),
      importedRows: (map['imported_rows'] as num).toInt(),
      duplicateRows: (map['duplicate_rows'] as num).toInt(),
      rejectedRows: (map['rejected_rows'] as num).toInt(),
      status: map['status'] as String,
      errorSummary: map['error_summary'] as String?,
      createdAt: (map['created_at'] as num).toInt(),
    );
  }
}
