import '../database/app_database.dart';
import '../models/sync_queue_model.dart';

class SyncQueueRepository {
  final AppDatabase _db;

  SyncQueueRepository(this._db);

  Future<List<SyncQueueItem>> getAllPending() async {
    final rows = await _db.query(
      'SELECT * FROM sync_queue ORDER BY created_at ASC;',
    );
    return rows.map(SyncQueueItem.fromMap).toList(growable: false);
  }

  Future<int> count() async {
    final rows = await _db.query('SELECT COUNT(*) AS cnt FROM sync_queue;');
    return (rows.first['cnt'] as num?)?.toInt() ?? 0;
  }

  Future<void> remove(String entityType, String entityId) async {
    await _db.update(
      'DELETE FROM sync_queue WHERE entity_type = ? AND entity_id = ?;',
      [entityType, entityId],
    );
  }

  Future<void> markFailure(
    String entityType,
    String entityId,
    String error,
  ) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.update(
      '''
      UPDATE sync_queue
      SET retry_count = retry_count + 1, last_error = ?, updated_at = ?
      WHERE entity_type = ? AND entity_id = ?;
      ''',
      [error, now, entityType, entityId],
    );
  }

  Future<void> clearAll() async {
    await _db.execute('DELETE FROM sync_queue;');
  }
}
