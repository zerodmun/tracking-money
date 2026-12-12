import 'package:uuid/uuid.dart';
import '../database/app_database.dart';
import '../database/sqlite_driver.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';

class CategoryRepository {
  final AppDatabase _db;
  static const _uuid = Uuid();

  CategoryRepository(this._db);

  Future<List<CategoryModel>> getAll({TransactionType? type}) async {
    final where = <String>['deleted_at IS NULL'];
    final args = <Object?>[];
    if (type != null) {
      where.add('type = ?');
      args.add(type.value);
    }
    final rows = await _db.query(
      '''
      SELECT * FROM categories
      WHERE ${where.join(' AND ')}
      ORDER BY is_default DESC, name ASC;
      ''',
      args,
    );
    return rows.map(CategoryModel.fromMap).toList(growable: false);
  }

  Future<CategoryModel?> getById(
    String id, {
    bool includeDeleted = false,
  }) async {
    final where = includeDeleted ? 'id = ?' : 'id = ? AND deleted_at IS NULL';
    final rows = await _db.query(
      'SELECT * FROM categories WHERE $where LIMIT 1;',
      [id],
    );
    if (rows.isEmpty) return null;
    return CategoryModel.fromMap(rows.first);
  }

  Future<void> upsert(CategoryModel category) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final syncStatus =
        category.userId != null ? SyncStatus.pending : category.syncStatus;
    final record = category.copyWith(syncStatus: syncStatus);

    final ops = <SqlBatchOperation>[
      _buildUpsertOp(record),
    ];
    if (record.syncStatus == SyncStatus.pending) {
      ops.add(_buildSyncQueueOp(record.id, 'upsert', now));
    }
    await _db.batch(ops);
  }

  Future<int> countActiveTransactions(String categoryId) async {
    final rows = await _db.query(
      '''
      SELECT COUNT(*) AS cnt FROM transactions
      WHERE category_id = ? AND deleted_at IS NULL;
      ''',
      [categoryId],
    );
    return (rows.first['cnt'] as num?)?.toInt() ?? 0;
  }

  /// Safely deletes a category. If [reassignToCategoryId] is provided,
  /// reassigns all transactions referencing [categoryId] in the same transaction.
  Future<void> deleteCategory(
    String categoryId, {
    String? reassignToCategoryId,
  }) async {
    final existing = await getById(categoryId, includeDeleted: true);
    if (existing == null) return;
    final activeRefs = await countActiveTransactions(categoryId);
    if (activeRefs > 0 && reassignToCategoryId == null) {
      throw StateError(
        'Kategori masih digunakan oleh $activeRefs transaksi. Pilih kategori pengganti terlebih dahulu.',
      );
    }
    if (reassignToCategoryId == categoryId) {
      throw ArgumentError('Kategori pengganti harus berbeda.');
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    final needsSync =
        existing.userId != null || existing.syncStatus == SyncStatus.synced;
    final nextSync =
        needsSync ? SyncStatus.pending.value : SyncStatus.local.value;

    final ops = <SqlBatchOperation>[];
    if (reassignToCategoryId != null && activeRefs > 0) {
      ops.add(SqlBatchOperation(
        '''
        UPDATE transactions
        SET category_id = ?,
            updated_at = ?,
            version = version + 1,
            sync_status = CASE WHEN user_id IS NOT NULL OR sync_status = 'synced' THEN 'pending' ELSE sync_status END
        WHERE category_id = ? AND deleted_at IS NULL;
        ''',
        [reassignToCategoryId, now, categoryId],
      ));
    }
    ops.add(SqlBatchOperation(
      '''
      UPDATE categories
      SET deleted_at = ?, updated_at = ?, version = version + 1, sync_status = ?
      WHERE id = ?;
      ''',
      [now, now, nextSync, categoryId],
    ));
    if (needsSync) {
      ops.add(_buildSyncQueueOp(categoryId, 'delete', now));
    }
    await _db.batch(ops);
  }

  Future<List<CategoryModel>> getPendingForSync() async {
    final rows = await _db.query('''
      SELECT * FROM categories
      WHERE sync_status IN ('pending', 'failed')
      ORDER BY updated_at ASC;
    ''');
    return rows.map(CategoryModel.fromMap).toList(growable: false);
  }

  Future<void> markSyncStatus(String id, SyncStatus status) async {
    await _db.update(
      'UPDATE categories SET sync_status = ? WHERE id = ?;',
      [status.value, id],
    );
  }

  Future<void> upsertFromRemote(CategoryModel remote) async {
    await _db.batch([
      _buildUpsertOp(remote.copyWith(syncStatus: SyncStatus.synced)),
    ]);
  }

  /// Links ONLY unowned local categories (`user_id IS NULL`) to [uid].
  Future<int> assignUserIdToLocalRecords(String uid) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final rows = await _db.query(
      'SELECT id FROM categories WHERE user_id IS NULL;',
    );
    if (rows.isEmpty) return 0;

    final ops = <SqlBatchOperation>[
      SqlBatchOperation(
        '''
        UPDATE categories
        SET user_id = ?, sync_status = 'pending', updated_at = ?
        WHERE user_id IS NULL;
        ''',
        [uid, now],
      ),
    ];
    for (final r in rows) {
      ops.add(_buildSyncQueueOp(r['id'] as String, 'upsert', now));
    }
    await _db.batch(ops);
    return rows.length;
  }

  SqlBatchOperation _buildUpsertOp(CategoryModel c) {
    return SqlBatchOperation(
      '''
      INSERT INTO categories (
        id, user_id, name, type, icon_key, color_value, is_default,
        version, created_at, updated_at, deleted_at, sync_status
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(id) DO UPDATE SET
        user_id = excluded.user_id,
        name = excluded.name,
        type = excluded.type,
        icon_key = excluded.icon_key,
        color_value = excluded.color_value,
        is_default = excluded.is_default,
        version = excluded.version,
        updated_at = excluded.updated_at,
        deleted_at = excluded.deleted_at,
        sync_status = excluded.sync_status;
      ''',
      [
        c.id,
        c.userId,
        c.name,
        c.type.value,
        c.iconKey,
        c.colorValue,
        c.isDefault ? 1 : 0,
        c.version,
        c.createdAt,
        c.updatedAt,
        c.deletedAt,
        c.syncStatus.value,
      ],
    );
  }

  SqlBatchOperation _buildSyncQueueOp(
    String entityId,
    String operation,
    int now,
  ) {
    return SqlBatchOperation(
      '''
      INSERT INTO sync_queue (
        id, entity_type, entity_id, operation, retry_count, last_error, created_at, updated_at
      ) VALUES (?, 'category', ?, ?, 0, NULL, ?, ?)
      ON CONFLICT(entity_type, entity_id) DO UPDATE SET
        operation = excluded.operation,
        retry_count = 0,
        last_error = NULL,
        updated_at = excluded.updated_at;
      ''',
      [_uuid.v4(), entityId, operation, now, now],
    );
  }
}
