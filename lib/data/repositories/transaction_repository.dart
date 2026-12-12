import 'package:uuid/uuid.dart';
import '../database/app_database.dart';
import '../database/sqlite_driver.dart';
import '../models/transaction_model.dart';

enum TransactionSortBy {
  dateDesc,
  dateAsc,
  amountDesc,
  amountAsc,
}

class TransactionTotals {
  final int totalIncome;
  final int totalExpense;

  const TransactionTotals({
    required this.totalIncome,
    required this.totalExpense,
  });

  int get balance => totalIncome - totalExpense;
}

class TransactionFilter {
  final String? search;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? categoryId;
  final TransactionType? type;
  final TransactionSortBy sortBy;

  const TransactionFilter({
    this.search,
    this.startDate,
    this.endDate,
    this.categoryId,
    this.type,
    this.sortBy = TransactionSortBy.dateDesc,
  });

  TransactionFilter copyWith({
    String? search,
    bool clearSearch = false,
    DateTime? startDate,
    bool clearStartDate = false,
    DateTime? endDate,
    bool clearEndDate = false,
    String? categoryId,
    bool clearCategoryId = false,
    TransactionType? type,
    bool clearType = false,
    TransactionSortBy? sortBy,
  }) {
    return TransactionFilter(
      search: clearSearch ? null : (search ?? this.search),
      startDate: clearStartDate ? null : (startDate ?? this.startDate),
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      categoryId: clearCategoryId ? null : (categoryId ?? this.categoryId),
      type: clearType ? null : (type ?? this.type),
      sortBy: sortBy ?? this.sortBy,
    );
  }

  bool get hasActiveFilters =>
      (search != null && search!.trim().isNotEmpty) ||
      startDate != null ||
      endDate != null ||
      categoryId != null ||
      type != null;
}

class TransactionRepository {
  final AppDatabase _db;
  static const _uuid = Uuid();

  TransactionRepository(this._db);

  Future<void> insert(TransactionModel tx) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final syncStatus = tx.userId != null ? SyncStatus.pending : tx.syncStatus;
    final record = tx.copyWith(syncStatus: syncStatus);

    final ops = <SqlBatchOperation>[
      _buildUpsertOp(record),
    ];
    if (record.userId != null) {
      ops.add(_buildSyncQueueOp(record.id, 'upsert', now));
    }
    await _db.batch(ops);
  }

  Future<void> insertBatch(List<TransactionModel> transactions) async {
    if (transactions.isEmpty) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    final ops = <SqlBatchOperation>[];
    for (final tx in transactions) {
      final syncStatus = tx.userId != null ? SyncStatus.pending : tx.syncStatus;
      final record = tx.copyWith(syncStatus: syncStatus);
      ops.add(_buildUpsertOp(record));
      if (record.userId != null) {
        ops.add(_buildSyncQueueOp(record.id, 'upsert', now));
      }
    }
    await _db.batch(ops);
  }

  Future<void> update(TransactionModel tx) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final updated = tx.copyWith(
      version: tx.version + 1,
      updatedAt: now,
      syncStatus: (tx.userId != null || tx.syncStatus == SyncStatus.synced)
          ? SyncStatus.pending
          : SyncStatus.local,
    );
    final ops = <SqlBatchOperation>[
      _buildUpsertOp(updated),
    ];
    if (updated.syncStatus == SyncStatus.pending) {
      ops.add(_buildSyncQueueOp(updated.id, 'upsert', now));
    }
    await _db.batch(ops);
  }

  Future<void> softDelete(String id) async {
    final existing = await getById(id, includeDeleted: true);
    if (existing == null) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    final needsSync =
        existing.userId != null || existing.syncStatus == SyncStatus.synced;
    final nextSyncStatus =
        needsSync ? SyncStatus.pending.value : SyncStatus.local.value;

    final ops = <SqlBatchOperation>[
      SqlBatchOperation(
        '''
        UPDATE transactions
        SET deleted_at = ?, updated_at = ?, version = version + 1, sync_status = ?
        WHERE id = ?;
        ''',
        [now, now, nextSyncStatus, id],
      ),
    ];
    if (needsSync) {
      ops.add(_buildSyncQueueOp(id, 'delete', now));
    }
    await _db.batch(ops);
  }

  Future<TransactionModel?> getById(
    String id, {
    bool includeDeleted = false,
  }) async {
    final where = includeDeleted ? 'id = ?' : 'id = ? AND deleted_at IS NULL';
    final rows = await _db.query(
      'SELECT * FROM transactions WHERE $where LIMIT 1;',
      [id],
    );
    if (rows.isEmpty) return null;
    return TransactionModel.fromMap(rows.first);
  }

  Future<List<TransactionModel>> getPaginated({
    TransactionFilter filter = const TransactionFilter(),
    int limit = 30,
    int offset = 0,
  }) async {
    final whereClauses = <String>['deleted_at IS NULL'];
    final args = <Object?>[];

    if (filter.search != null && filter.search!.trim().isNotEmpty) {
      final pattern = '%${filter.search!.trim().toLowerCase()}%';
      whereClauses.add(
        '(LOWER(title) LIKE ? OR LOWER(COALESCE(description, \'\')) LIKE ? OR LOWER(COALESCE(notes, \'\')) LIKE ?)',
      );
      args.addAll([pattern, pattern, pattern]);
    }
    if (filter.startDate != null) {
      whereClauses.add('transaction_date >= ?');
      args.add(filter.startDate!.millisecondsSinceEpoch);
    }
    if (filter.endDate != null) {
      whereClauses.add('transaction_date <= ?');
      args.add(filter.endDate!.millisecondsSinceEpoch);
    }
    if (filter.categoryId != null) {
      whereClauses.add('category_id = ?');
      args.add(filter.categoryId);
    }
    if (filter.type != null) {
      whereClauses.add('type = ?');
      args.add(filter.type!.value);
    }

    final orderBy = switch (filter.sortBy) {
      TransactionSortBy.dateDesc => 'transaction_date DESC, created_at DESC',
      TransactionSortBy.dateAsc => 'transaction_date ASC, created_at ASC',
      TransactionSortBy.amountDesc => 'amount DESC, transaction_date DESC',
      TransactionSortBy.amountAsc => 'amount ASC, transaction_date DESC',
    };

    args.addAll([limit, offset]);
    final rows = await _db.query(
      '''
      SELECT * FROM transactions
      WHERE ${whereClauses.join(' AND ')}
      ORDER BY $orderBy
      LIMIT ? OFFSET ?;
      ''',
      args,
    );
    return rows.map(TransactionModel.fromMap).toList(growable: false);
  }

  Future<List<TransactionModel>> getByDateRange({
    required DateTime start,
    required DateTime end,
    TransactionType? type,
    String? categoryId,
  }) async {
    final whereClauses = <String>[
      'deleted_at IS NULL',
      'transaction_date >= ?',
      'transaction_date <= ?',
    ];
    final args = <Object?>[
      start.millisecondsSinceEpoch,
      end.millisecondsSinceEpoch,
    ];

    if (type != null) {
      whereClauses.add('type = ?');
      args.add(type.value);
    }
    if (categoryId != null) {
      whereClauses.add('category_id = ?');
      args.add(categoryId);
    }

    final rows = await _db.query(
      '''
      SELECT * FROM transactions
      WHERE ${whereClauses.join(' AND ')}
      ORDER BY transaction_date DESC, created_at DESC;
      ''',
      args,
    );
    return rows.map(TransactionModel.fromMap).toList(growable: false);
  }

  Future<List<TransactionModel>> getAllActive() async {
    final rows = await _db.query(
      '''
      SELECT * FROM transactions
      WHERE deleted_at IS NULL
      ORDER BY transaction_date DESC, created_at DESC;
      ''',
    );
    return rows.map(TransactionModel.fromMap).toList(growable: false);
  }

  Future<TransactionTotals> getTotals() async {
    final rows = await _db.query('''
      SELECT
        COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END), 0) AS total_income,
        COALESCE(SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END), 0) AS total_expense
      FROM transactions
      WHERE deleted_at IS NULL;
    ''');
    if (rows.isEmpty) {
      return const TransactionTotals(totalIncome: 0, totalExpense: 0);
    }
    return TransactionTotals(
      totalIncome: (rows.first['total_income'] as num?)?.toInt() ?? 0,
      totalExpense: (rows.first['total_expense'] as num?)?.toInt() ?? 0,
    );
  }

  Future<int> getExpenseTotalInRange(DateTime start, DateTime end) async {
    final rows = await _db.query(
      '''
      SELECT COALESCE(SUM(amount), 0) AS total
      FROM transactions
      WHERE deleted_at IS NULL
        AND type = 'expense'
        AND transaction_date >= ?
        AND transaction_date <= ?;
      ''',
      [start.millisecondsSinceEpoch, end.millisecondsSinceEpoch],
    );
    if (rows.isEmpty) return 0;
    return (rows.first['total'] as num?)?.toInt() ?? 0;
  }

  Future<Set<String>> getExistingFingerprints() async {
    final rows = await _db.query('''
      SELECT import_fingerprint
      FROM transactions
      WHERE deleted_at IS NULL AND import_fingerprint IS NOT NULL;
    ''');
    return rows
        .map((r) => r['import_fingerprint'] as String)
        .toSet();
  }

  Future<List<TransactionModel>> getPendingForSync() async {
    final rows = await _db.query('''
      SELECT * FROM transactions
      WHERE sync_status IN ('pending', 'failed')
      ORDER BY updated_at ASC;
    ''');
    return rows.map(TransactionModel.fromMap).toList(growable: false);
  }

  Future<int> countPendingSync() async {
    final rows = await _db.query('''
      SELECT COUNT(*) AS cnt FROM transactions
      WHERE sync_status IN ('pending', 'failed');
    ''');
    return (rows.first['cnt'] as num?)?.toInt() ?? 0;
  }

  Future<void> markSyncStatus(String id, SyncStatus status) async {
    await _db.update(
      'UPDATE transactions SET sync_status = ? WHERE id = ?;',
      [status.value, id],
    );
  }

  Future<void> upsertFromRemote(TransactionModel remote) async {
    await _db.batch([
      _buildUpsertOp(remote.copyWith(syncStatus: SyncStatus.synced)),
    ]);
  }

  Future<void> upsertBatchFromRemote(List<TransactionModel> remotes) async {
    if (remotes.isEmpty) return;
    await _db.batch(
      remotes
          .map((r) => _buildUpsertOp(r.copyWith(syncStatus: SyncStatus.synced)))
          .toList(growable: false),
    );
  }

  /// Links ONLY unowned local transactions (`user_id IS NULL`) to [uid].
  /// Never steals records belonging to another account.
  Future<int> assignUserIdToLocalRecords(String uid) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final localRows = await _db.query(
      'SELECT id FROM transactions WHERE user_id IS NULL;',
    );
    if (localRows.isEmpty) return 0;

    final ops = <SqlBatchOperation>[
      SqlBatchOperation(
        '''
        UPDATE transactions
        SET user_id = ?, sync_status = 'pending', updated_at = ?
        WHERE user_id IS NULL;
        ''',
        [uid, now],
      ),
    ];
    for (final row in localRows) {
      ops.add(_buildSyncQueueOp(row['id'] as String, 'upsert', now));
    }
    await _db.batch(ops);
    return localRows.length;
  }

  SqlBatchOperation _buildUpsertOp(TransactionModel tx) {
    return SqlBatchOperation(
      '''
      INSERT INTO transactions (
        id, user_id, title, description, amount, type, category_id,
        transaction_date, payment_method, notes, import_fingerprint,
        version, created_at, updated_at, deleted_at, sync_status
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(id) DO UPDATE SET
        user_id = excluded.user_id,
        title = excluded.title,
        description = excluded.description,
        amount = excluded.amount,
        type = excluded.type,
        category_id = excluded.category_id,
        transaction_date = excluded.transaction_date,
        payment_method = excluded.payment_method,
        notes = excluded.notes,
        import_fingerprint = excluded.import_fingerprint,
        version = excluded.version,
        updated_at = excluded.updated_at,
        deleted_at = excluded.deleted_at,
        sync_status = excluded.sync_status;
      ''',
      [
        tx.id,
        tx.userId,
        tx.title,
        tx.description,
        tx.amount,
        tx.type.value,
        tx.categoryId,
        tx.transactionDate,
        tx.paymentMethod,
        tx.notes,
        tx.importFingerprint,
        tx.version,
        tx.createdAt,
        tx.updatedAt,
        tx.deletedAt,
        tx.syncStatus.value,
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
      ) VALUES (?, 'transaction', ?, ?, 0, NULL, ?, ?)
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
