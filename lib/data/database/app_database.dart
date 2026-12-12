import '../../core/constants/app_constants.dart';
import '../../core/constants/default_categories.dart';
import 'sqlite_driver.dart';

class AppDatabase {
  final SqliteDriver driver;
  final String dbName;
  bool _initialized = false;

  AppDatabase({
    SqliteDriver? driver,
    this.dbName = AppConstants.databaseName,
  }) : driver = driver ?? AndroidSqliteDriver();

  Future<void> initialize() async {
    if (_initialized) return;
    final currentVersion = await driver.open(dbName);
    if (currentVersion < AppConstants.databaseVersion) {
      await _migrate(currentVersion, AppConstants.databaseVersion);
    }
    _initialized = true;
  }

  Future<void> _migrate(int fromVersion, int toVersion) async {
    if (fromVersion < 1) {
      final now = DateTime.now().millisecondsSinceEpoch;
      final ops = <SqlBatchOperation>[
        const SqlBatchOperation('''
          CREATE TABLE IF NOT EXISTS users (
            uid TEXT PRIMARY KEY,
            email TEXT NOT NULL,
            display_name TEXT,
            last_sync_at INTEGER,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL
          );
        '''),
        const SqlBatchOperation('''
          CREATE TABLE IF NOT EXISTS categories (
            id TEXT PRIMARY KEY,
            user_id TEXT,
            name TEXT NOT NULL,
            type TEXT NOT NULL CHECK(type IN ('income', 'expense')),
            icon_key TEXT NOT NULL,
            color_value INTEGER NOT NULL,
            is_default INTEGER NOT NULL DEFAULT 0,
            version INTEGER NOT NULL DEFAULT 1,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL,
            deleted_at INTEGER,
            sync_status TEXT NOT NULL DEFAULT 'local'
          );
        '''),
        const SqlBatchOperation('''
          CREATE TABLE IF NOT EXISTS transactions (
            id TEXT PRIMARY KEY,
            user_id TEXT,
            title TEXT NOT NULL,
            description TEXT,
            amount INTEGER NOT NULL CHECK(amount > 0),
            type TEXT NOT NULL CHECK(type IN ('income', 'expense')),
            category_id TEXT NOT NULL,
            transaction_date INTEGER NOT NULL,
            payment_method TEXT,
            notes TEXT,
            import_fingerprint TEXT,
            version INTEGER NOT NULL DEFAULT 1,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL,
            deleted_at INTEGER,
            sync_status TEXT NOT NULL DEFAULT 'local',
            FOREIGN KEY (category_id) REFERENCES categories(id) ON UPDATE CASCADE
          );
        '''),
        const SqlBatchOperation('''
          CREATE TABLE IF NOT EXISTS sync_queue (
            id TEXT PRIMARY KEY,
            entity_type TEXT NOT NULL,
            entity_id TEXT NOT NULL,
            operation TEXT NOT NULL,
            retry_count INTEGER NOT NULL DEFAULT 0,
            last_error TEXT,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL
          );
        '''),
        const SqlBatchOperation('''
          CREATE TABLE IF NOT EXISTS app_settings (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL,
            updated_at INTEGER NOT NULL
          );
        '''),
        const SqlBatchOperation('''
          CREATE TABLE IF NOT EXISTS import_history (
            id TEXT PRIMARY KEY,
            file_name TEXT NOT NULL,
            sheet_name TEXT,
            file_format TEXT NOT NULL,
            total_rows INTEGER NOT NULL,
            imported_rows INTEGER NOT NULL,
            duplicate_rows INTEGER NOT NULL,
            rejected_rows INTEGER NOT NULL,
            status TEXT NOT NULL,
            error_summary TEXT,
            created_at INTEGER NOT NULL
          );
        '''),
        // Indexes for fast filtering, reports, pagination, and sync
        const SqlBatchOperation(
          'CREATE INDEX IF NOT EXISTS idx_tx_date ON transactions(transaction_date DESC);',
        ),
        const SqlBatchOperation(
          'CREATE INDEX IF NOT EXISTS idx_tx_type_date ON transactions(type, transaction_date DESC);',
        ),
        const SqlBatchOperation(
          'CREATE INDEX IF NOT EXISTS idx_tx_category ON transactions(category_id);',
        ),
        const SqlBatchOperation(
          'CREATE INDEX IF NOT EXISTS idx_tx_deleted ON transactions(deleted_at);',
        ),
        const SqlBatchOperation(
          'CREATE INDEX IF NOT EXISTS idx_tx_sync ON transactions(sync_status);',
        ),
        const SqlBatchOperation(
          'CREATE INDEX IF NOT EXISTS idx_tx_fingerprint ON transactions(import_fingerprint);',
        ),
        const SqlBatchOperation(
          'CREATE INDEX IF NOT EXISTS idx_cat_type ON categories(type, deleted_at);',
        ),
        const SqlBatchOperation(
          'CREATE UNIQUE INDEX IF NOT EXISTS idx_sync_queue_entity ON sync_queue(entity_type, entity_id);',
        ),
      ];

      // Seed default categories atomically
      for (final cat in DefaultCategories.buildInitialCategories(now)) {
        ops.add(SqlBatchOperation(
          '''
          INSERT OR IGNORE INTO categories (
            id, user_id, name, type, icon_key, color_value, is_default,
            version, created_at, updated_at, deleted_at, sync_status
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
          ''',
          [
            cat.id,
            cat.userId,
            cat.name,
            cat.type.value,
            cat.iconKey,
            cat.colorValue,
            cat.isDefault ? 1 : 0,
            cat.version,
            cat.createdAt,
            cat.updatedAt,
            cat.deletedAt,
            cat.syncStatus.value,
          ],
        ));
      }

      // Default app settings
      ops.addAll([
        SqlBatchOperation(
          'INSERT OR IGNORE INTO app_settings (key, value, updated_at) VALUES (?, ?, ?);',
          ['theme_mode', 'system', now],
        ),
        SqlBatchOperation(
          'INSERT OR IGNORE INTO app_settings (key, value, updated_at) VALUES (?, ?, ?);',
          ['use_dynamic_color', 'true', now],
        ),
        SqlBatchOperation(
          'INSERT OR IGNORE INTO app_settings (key, value, updated_at) VALUES (?, ?, ?);',
          ['currency', AppConstants.defaultCurrency, now],
        ),
        SqlBatchOperation(
          'INSERT OR IGNORE INTO app_settings (key, value, updated_at) VALUES (?, ?, ?);',
          ['locale', AppConstants.defaultLocale, now],
        ),
        SqlBatchOperation(
          'INSERT OR IGNORE INTO app_settings (key, value, updated_at) VALUES (?, ?, ?);',
          ['auto_sync', 'true', now],
        ),
      ]);

      await driver.batch(dbName, ops);
      await driver.setVersion(dbName, 2);
      return;
    }

    if (fromVersion < 2) {
      final now = DateTime.now().millisecondsSinceEpoch;
      final ops = <SqlBatchOperation>[];
      final newDefaults = DefaultCategories.buildInitialCategories(now);
      final newIds = newDefaults.map((c) => c.id).toSet();

      for (final cat in newDefaults) {
        ops.add(SqlBatchOperation(
          '''
          INSERT OR IGNORE INTO categories (
            id, user_id, name, type, icon_key, color_value, is_default,
            version, created_at, updated_at, deleted_at, sync_status
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
          ''',
          [
            cat.id,
            cat.userId,
            cat.name,
            cat.type.value,
            cat.iconKey,
            cat.colorValue,
            1,
            cat.version,
            cat.createdAt,
            cat.updatedAt,
            null,
            cat.syncStatus.value,
          ],
        ));
      }

      // Soft-delete old unused default categories while preserving any referenced ones
      final placeholders = List.filled(newIds.length, '?').join(',');
      ops.add(SqlBatchOperation(
        '''
        UPDATE categories
        SET deleted_at = ?, updated_at = ?, version = version + 1
        WHERE is_default = 1
          AND deleted_at IS NULL
          AND id NOT IN ($placeholders)
          AND id NOT IN (
            SELECT DISTINCT category_id FROM transactions WHERE deleted_at IS NULL
          );
        ''',
        [now, now, ...newIds],
      ));

      await driver.batch(dbName, ops);
      await driver.setVersion(dbName, 2);
    }
  }

  Future<List<Map<String, Object?>>> query(
    String sql, [
    List<Object?> args = const [],
  ]) =>
      driver.query(dbName, sql, args);

  Future<void> execute(String sql, [List<Object?> args = const []]) =>
      driver.execute(dbName, sql, args);

  Future<int> update(String sql, [List<Object?> args = const []]) =>
      driver.update(dbName, sql, args);

  Future<int> batch(List<SqlBatchOperation> operations) =>
      driver.batch(dbName, operations);

  /// Clears all account-scoped local data (transactions, sync queue, import history,
  /// user-specific categories, last_sync_at) and restores clean default categories.
  /// Used when logging out or switching to a different account so Account A's data
  /// never leaks into Account B.
  Future<void> clearAccountScopedData() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final ops = <SqlBatchOperation>[
      const SqlBatchOperation('DELETE FROM sync_queue;'),
      const SqlBatchOperation('DELETE FROM transactions;'),
      const SqlBatchOperation('DELETE FROM categories;'),
      const SqlBatchOperation('DELETE FROM import_history;'),
      const SqlBatchOperation(
        "DELETE FROM app_settings WHERE key = 'last_sync_at';",
      ),
    ];

    for (final cat in DefaultCategories.buildInitialCategories(now)) {
      ops.add(SqlBatchOperation(
        '''
        INSERT INTO categories (
          id, user_id, name, type, icon_key, color_value, is_default,
          version, created_at, updated_at, deleted_at, sync_status
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
        ''',
        [
          cat.id,
          null,
          cat.name,
          cat.type.value,
          cat.iconKey,
          cat.colorValue,
          1,
          1,
          now,
          now,
          null,
          'local',
        ],
      ));
    }

    await driver.batch(dbName, ops);
  }

  Future<void> close() async {
    await driver.close(dbName);
    _initialized = false;
  }
}
