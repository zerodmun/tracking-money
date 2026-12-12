import '../database/app_database.dart';
import '../models/app_settings_model.dart';

class SettingsRepository {
  final AppDatabase _db;

  SettingsRepository(this._db);

  Future<AppSettingsModel> load() async {
    final rows = await _db.query('SELECT key, value FROM app_settings;');
    final map = <String, String>{};
    for (final row in rows) {
      map[row['key'] as String] = row['value'] as String;
    }
    final rawLocale = map['locale'] ?? 'system';
    final normalizedLocale = switch (rawLocale) {
      'id' || 'id_ID' => 'id',
      'en' || 'en_US' => 'en',
      _ => 'system',
    };
    return AppSettingsModel(
      themeMode: AppSettingsModel.parseThemeMode(map['theme_mode']),
      useDynamicColor: (map['use_dynamic_color'] ?? 'true') == 'true',
      currency: map['currency'] ?? 'IDR',
      locale: normalizedLocale,
      autoSync: (map['auto_sync'] ?? 'true') == 'true',
      lastSyncAt: int.tryParse(map['last_sync_at'] ?? ''),
    );
  }

  Future<void> setSetting(String key, String value) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.execute(
      '''
      INSERT INTO app_settings (key, value, updated_at)
      VALUES (?, ?, ?)
      ON CONFLICT(key) DO UPDATE SET value = excluded.value, updated_at = excluded.updated_at;
      ''',
      [key, value, now],
    );
  }

  Future<String?> getSetting(String key) async {
    final rows = await _db.query(
      'SELECT value FROM app_settings WHERE key = ? LIMIT 1;',
      [key],
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> clearAccountScopedData() => _db.clearAccountScopedData();

  Future<void> deleteSetting(String key) async {
    await _db.update('DELETE FROM app_settings WHERE key = ?;', [key]);
  }

  Future<void> upsertUserProfile({
    required String uid,
    required String email,
    String? displayName,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.execute(
      '''
      INSERT INTO users (uid, email, display_name, created_at, updated_at)
      VALUES (?, ?, ?, ?, ?)
      ON CONFLICT(uid) DO UPDATE SET
        email = excluded.email,
        display_name = excluded.display_name,
        updated_at = excluded.updated_at;
      ''',
      [uid, email, displayName, now, now],
    );
  }

  Future<void> updateUserLastSync(String uid, int epochMs) async {
    await _db.execute(
      'UPDATE users SET last_sync_at = ?, updated_at = ? WHERE uid = ?;',
      [epochMs, epochMs, uid],
    );
    await setSetting('last_sync_at', epochMs.toString());
  }
}
