import 'dart:ffi';
import 'dart:io';
import 'package:ffi/ffi.dart';
import 'package:tracking_money/data/database/sqlite_driver.dart';

typedef _Sqlite3OpenNative = Int32 Function(
  Pointer<Utf8> filename,
  Pointer<Pointer<Void>> ppDb,
);
typedef _Sqlite3OpenDart = int Function(
  Pointer<Utf8> filename,
  Pointer<Pointer<Void>> ppDb,
);

typedef _Sqlite3CloseNative = Int32 Function(Pointer<Void> db);
typedef _Sqlite3CloseDart = int Function(Pointer<Void> db);

typedef _Sqlite3PrepareV2Native = Int32 Function(
  Pointer<Void> db,
  Pointer<Utf8> zSql,
  Int32 nByte,
  Pointer<Pointer<Void>> ppStmt,
  Pointer<Pointer<Utf8>> pzTail,
);
typedef _Sqlite3PrepareV2Dart = int Function(
  Pointer<Void> db,
  Pointer<Utf8> zSql,
  int nByte,
  Pointer<Pointer<Void>> ppStmt,
  Pointer<Pointer<Utf8>> pzTail,
);

typedef _Sqlite3StepNative = Int32 Function(Pointer<Void> stmt);
typedef _Sqlite3StepDart = int Function(Pointer<Void> stmt);

typedef _Sqlite3FinalizeNative = Int32 Function(Pointer<Void> stmt);
typedef _Sqlite3FinalizeDart = int Function(Pointer<Void> stmt);

typedef _Sqlite3ChangesNative = Int32 Function(Pointer<Void> db);
typedef _Sqlite3ChangesDart = int Function(Pointer<Void> db);

typedef _Sqlite3ColumnCountNative = Int32 Function(Pointer<Void> stmt);
typedef _Sqlite3ColumnCountDart = int Function(Pointer<Void> stmt);

typedef _Sqlite3ColumnTypeNative = Int32 Function(Pointer<Void> stmt, Int32 iCol);
typedef _Sqlite3ColumnTypeDart = int Function(Pointer<Void> stmt, int iCol);

typedef _Sqlite3ColumnNameNative = Pointer<Utf8> Function(Pointer<Void> stmt, Int32 n);
typedef _Sqlite3ColumnNameDart = Pointer<Utf8> Function(Pointer<Void> stmt, int n);

typedef _Sqlite3ColumnInt64Native = Int64 Function(Pointer<Void> stmt, Int32 iCol);
typedef _Sqlite3ColumnInt64Dart = int Function(Pointer<Void> stmt, int iCol);

typedef _Sqlite3ColumnDoubleNative = Double Function(Pointer<Void> stmt, Int32 iCol);
typedef _Sqlite3ColumnDoubleDart = double Function(Pointer<Void> stmt, int iCol);

typedef _Sqlite3ColumnTextNative = Pointer<Utf8> Function(Pointer<Void> stmt, Int32 iCol);
typedef _Sqlite3ColumnTextDart = Pointer<Utf8> Function(Pointer<Void> stmt, int iCol);

typedef _Sqlite3BindNullNative = Int32 Function(Pointer<Void> stmt, Int32 idx);
typedef _Sqlite3BindNullDart = int Function(Pointer<Void> stmt, int idx);

typedef _Sqlite3BindInt64Native = Int32 Function(Pointer<Void> stmt, Int32 idx, Int64 val);
typedef _Sqlite3BindInt64Dart = int Function(Pointer<Void> stmt, int idx, int val);

typedef _Sqlite3BindDoubleNative = Int32 Function(Pointer<Void> stmt, Int32 idx, Double val);
typedef _Sqlite3BindDoubleDart = int Function(Pointer<Void> stmt, int idx, double val);

typedef _Sqlite3BindTextNative = Int32 Function(
  Pointer<Void> stmt,
  Int32 idx,
  Pointer<Utf8> val,
  Int32 nBytes,
  IntPtr destructor,
);
typedef _Sqlite3BindTextDart = int Function(
  Pointer<Void> stmt,
  int idx,
  Pointer<Utf8> val,
  int nBytes,
  int destructor,
);

typedef _Sqlite3ErrmsgNative = Pointer<Utf8> Function(Pointer<Void> db);
typedef _Sqlite3ErrmsgDart = Pointer<Utf8> Function(Pointer<Void> db);

/// Real SQLite test driver using macOS system `/usr/lib/libsqlite3.dylib`.
/// Allows running real SQLite schema, index, transaction, and persistence tests.
class FfiSqliteDriver implements SqliteDriver {
  static final DynamicLibrary _lib = DynamicLibrary.open('/usr/lib/libsqlite3.dylib');

  static final _open =
      _lib.lookupFunction<_Sqlite3OpenNative, _Sqlite3OpenDart>('sqlite3_open');
  static final _close =
      _lib.lookupFunction<_Sqlite3CloseNative, _Sqlite3CloseDart>('sqlite3_close');
  static final _prepare =
      _lib.lookupFunction<_Sqlite3PrepareV2Native, _Sqlite3PrepareV2Dart>('sqlite3_prepare_v2');
  static final _step =
      _lib.lookupFunction<_Sqlite3StepNative, _Sqlite3StepDart>('sqlite3_step');
  static final _finalize =
      _lib.lookupFunction<_Sqlite3FinalizeNative, _Sqlite3FinalizeDart>('sqlite3_finalize');
  static final _changes =
      _lib.lookupFunction<_Sqlite3ChangesNative, _Sqlite3ChangesDart>('sqlite3_changes');
  static final _colCount =
      _lib.lookupFunction<_Sqlite3ColumnCountNative, _Sqlite3ColumnCountDart>('sqlite3_column_count');
  static final _colType =
      _lib.lookupFunction<_Sqlite3ColumnTypeNative, _Sqlite3ColumnTypeDart>('sqlite3_column_type');
  static final _colName =
      _lib.lookupFunction<_Sqlite3ColumnNameNative, _Sqlite3ColumnNameDart>('sqlite3_column_name');
  static final _colInt64 =
      _lib.lookupFunction<_Sqlite3ColumnInt64Native, _Sqlite3ColumnInt64Dart>('sqlite3_column_int64');
  static final _colDouble =
      _lib.lookupFunction<_Sqlite3ColumnDoubleNative, _Sqlite3ColumnDoubleDart>('sqlite3_column_double');
  static final _colText =
      _lib.lookupFunction<_Sqlite3ColumnTextNative, _Sqlite3ColumnTextDart>('sqlite3_column_text');
  static final _bindNull =
      _lib.lookupFunction<_Sqlite3BindNullNative, _Sqlite3BindNullDart>('sqlite3_bind_null');
  static final _bindInt64 =
      _lib.lookupFunction<_Sqlite3BindInt64Native, _Sqlite3BindInt64Dart>('sqlite3_bind_int64');
  static final _bindDouble =
      _lib.lookupFunction<_Sqlite3BindDoubleNative, _Sqlite3BindDoubleDart>('sqlite3_bind_double');
  static final _bindText =
      _lib.lookupFunction<_Sqlite3BindTextNative, _Sqlite3BindTextDart>('sqlite3_bind_text');
  static final _errmsg =
      _lib.lookupFunction<_Sqlite3ErrmsgNative, _Sqlite3ErrmsgDart>('sqlite3_errmsg');

  static const int _sqliteOk = 0;
  static const int _sqliteRow = 100;
  static const int _sqliteDone = 101;
  static const int _sqliteTransient = -1;

  final Map<String, Pointer<Void>> _dbs = {};
  final String? baseDir;

  FfiSqliteDriver({this.baseDir});

  String _resolvePath(String dbName) {
    if (dbName == ':memory:') return ':memory:';
    if (baseDir != null) return '$baseDir/$dbName';
    return dbName;
  }

  Pointer<Void> _require(String dbName) {
    final db = _dbs[dbName];
    if (db == null) throw StateError('DB $dbName not open');
    return db;
  }

  @override
  Future<int> open(String dbName) async {
    if (_dbs.containsKey(dbName)) {
      return await getVersion(dbName);
    }
    final pathPtr = _resolvePath(dbName).toNativeUtf8();
    final ppDb = calloc<Pointer<Void>>();
    try {
      final rc = _open(pathPtr, ppDb);
      if (rc != _sqliteOk) {
        throw StateError('Failed to open SQLite DB $dbName (rc=$rc)');
      }
      _dbs[dbName] = ppDb.value;
      await execute(dbName, 'PRAGMA foreign_keys = ON;');
      return await getVersion(dbName);
    } finally {
      calloc.free(pathPtr);
      calloc.free(ppDb);
    }
  }

  @override
  Future<int> getVersion(String dbName) async {
    final rows = await query(dbName, 'PRAGMA user_version;');
    if (rows.isEmpty) return 0;
    return (rows.first.values.first as num?)?.toInt() ?? 0;
  }

  @override
  Future<void> setVersion(String dbName, int version) async {
    await execute(dbName, 'PRAGMA user_version = $version;');
  }

  @override
  Future<void> execute(
    String dbName,
    String sql, [
    List<Object?> args = const [],
  ]) async {
    final db = _require(dbName);
    _runStatement(db, sql, args, collectRows: false);
  }

  @override
  Future<List<Map<String, Object?>>> query(
    String dbName,
    String sql, [
    List<Object?> args = const [],
  ]) async {
    final db = _require(dbName);
    return _runStatement(db, sql, args, collectRows: true);
  }

  @override
  Future<int> update(
    String dbName,
    String sql, [
    List<Object?> args = const [],
  ]) async {
    final db = _require(dbName);
    _runStatement(db, sql, args, collectRows: false);
    return _changes(db);
  }

  @override
  Future<int> batch(String dbName, List<SqlBatchOperation> operations) async {
    final db = _require(dbName);
    _runStatement(db, 'BEGIN TRANSACTION;', const [], collectRows: false);
    try {
      for (final op in operations) {
        _runStatement(db, op.sql, op.args, collectRows: false);
      }
      _runStatement(db, 'COMMIT;', const [], collectRows: false);
      return operations.length;
    } catch (_) {
      _runStatement(db, 'ROLLBACK;', const [], collectRows: false);
      rethrow;
    }
  }

  @override
  Future<void> close(String dbName) async {
    final db = _dbs.remove(dbName);
    if (db != null) {
      _close(db);
    }
  }

  @override
  Future<void> deleteDb(String dbName) async {
    await close(dbName);
    final path = _resolvePath(dbName);
    if (path != ':memory:') {
      final f = File(path);
      if (f.existsSync()) f.deleteSync();
    }
  }

  List<Map<String, Object?>> _runStatement(
    Pointer<Void> db,
    String sql,
    List<Object?> args, {
    required bool collectRows,
  }) {
    final sqlPtr = sql.toNativeUtf8();
    final ppStmt = calloc<Pointer<Void>>();
    final allocatedStrings = <Pointer<Utf8>>[];
    try {
      final prepRc = _prepare(db, sqlPtr, -1, ppStmt, nullptr);
      if (prepRc != _sqliteOk) {
        final msg = _errmsg(db).toDartString();
        throw StateError('SQLite prepare error: $msg | SQL: $sql');
      }
      final stmt = ppStmt.value;
      try {
        for (var i = 0; i < args.length; i++) {
          final idx = i + 1;
          final v = args[i];
          if (v == null) {
            _bindNull(stmt, idx);
          } else if (v is int) {
            _bindInt64(stmt, idx, v);
          } else if (v is bool) {
            _bindInt64(stmt, idx, v ? 1 : 0);
          } else if (v is double) {
            _bindDouble(stmt, idx, v);
          } else {
            final ptr = v.toString().toNativeUtf8();
            allocatedStrings.add(ptr);
            _bindText(stmt, idx, ptr, -1, _sqliteTransient);
          }
        }

        final rows = <Map<String, Object?>>[];
        while (true) {
          final rc = _step(stmt);
          if (rc == _sqliteRow) {
            if (collectRows) {
              final count = _colCount(stmt);
              final row = <String, Object?>{};
              for (var c = 0; c < count; c++) {
                final name = _colName(stmt, c).toDartString();
                final type = _colType(stmt, c);
                row[name] = switch (type) {
                  1 => _colInt64(stmt, c),
                  2 => _colDouble(stmt, c),
                  3 => _colText(stmt, c).toDartString(),
                  5 => null,
                  _ => _colText(stmt, c).toDartString(),
                };
              }
              rows.add(row);
            }
          } else if (rc == _sqliteDone) {
            break;
          } else {
            final msg = _errmsg(db).toDartString();
            throw StateError('SQLite step error (rc=$rc): $msg | SQL: $sql');
          }
        }
        return rows;
      } finally {
        _finalize(stmt);
      }
    } finally {
      calloc.free(sqlPtr);
      calloc.free(ppStmt);
      for (final ptr in allocatedStrings) {
        calloc.free(ptr);
      }
    }
  }
}
