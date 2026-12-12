import 'package:flutter/services.dart';

class SqlBatchOperation {
  final String sql;
  final List<Object?> args;

  const SqlBatchOperation(this.sql, [this.args = const []]);

  Map<String, Object?> toMap() => {'sql': sql, 'args': args};
}

abstract class SqliteDriver {
  Future<int> open(String dbName);
  Future<int> getVersion(String dbName);
  Future<void> setVersion(String dbName, int version);
  Future<void> execute(String dbName, String sql, [List<Object?> args = const []]);
  Future<List<Map<String, Object?>>> query(
    String dbName,
    String sql, [
    List<Object?> args = const [],
  ]);
  Future<int> update(String dbName, String sql, [List<Object?> args = const []]);
  Future<int> batch(String dbName, List<SqlBatchOperation> operations);
  Future<void> close(String dbName);
  Future<void> deleteDb(String dbName);
}

class AndroidSqliteDriver implements SqliteDriver {
  static const MethodChannel _channel =
      MethodChannel('com.trackingmoney.app/sqlite');

  @override
  Future<int> open(String dbName) async {
    final result = await _channel.invokeMapMethod<String, dynamic>(
      'open',
      {'name': dbName},
    );
    return (result?['version'] as num?)?.toInt() ?? 0;
  }

  @override
  Future<int> getVersion(String dbName) async {
    final v = await _channel.invokeMethod<int>('getVersion', {'name': dbName});
    return v ?? 0;
  }

  @override
  Future<void> setVersion(String dbName, int version) async {
    await _channel.invokeMethod<void>(
      'setVersion',
      {'name': dbName, 'version': version},
    );
  }

  @override
  Future<void> execute(
    String dbName,
    String sql, [
    List<Object?> args = const [],
  ]) async {
    await _channel.invokeMethod<void>(
      'execute',
      {'name': dbName, 'sql': sql, 'args': args},
    );
  }

  @override
  Future<List<Map<String, Object?>>> query(
    String dbName,
    String sql, [
    List<Object?> args = const [],
  ]) async {
    final raw = await _channel.invokeMethod<List<dynamic>>(
      'query',
      {'name': dbName, 'sql': sql, 'args': args},
    );
    if (raw == null) return const [];
    return raw
        .map((e) => Map<String, Object?>.from(e as Map))
        .toList(growable: false);
  }

  @override
  Future<int> update(
    String dbName,
    String sql, [
    List<Object?> args = const [],
  ]) async {
    final affected = await _channel.invokeMethod<int>(
      'update',
      {'name': dbName, 'sql': sql, 'args': args},
    );
    return affected ?? 0;
  }

  @override
  Future<int> batch(String dbName, List<SqlBatchOperation> operations) async {
    final count = await _channel.invokeMethod<int>(
      'batch',
      {
        'name': dbName,
        'operations': operations.map((op) => op.toMap()).toList(),
      },
    );
    return count ?? 0;
  }

  @override
  Future<void> close(String dbName) async {
    await _channel.invokeMethod<void>('close', {'name': dbName});
  }

  @override
  Future<void> deleteDb(String dbName) async {
    await _channel.invokeMethod<void>('deleteDb', {'name': dbName});
  }
}
