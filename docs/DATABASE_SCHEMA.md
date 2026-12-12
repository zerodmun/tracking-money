# Dokumentasi Skema Database SQLite — Tracking-Money

Database lokal (`tracking_money.db`, versi skema `1`) menggunakan SQLite bawaan Android (`android.database.sqlite.SQLiteDatabase`) dalam mode **WAL (Write-Ahead Logging)** dengan `PRAGMA foreign_keys = ON` dan dieksekusi di *single-thread background executor* agar tidak memblokir UI.

## Prinsip Penyimpanan

1. **Integer-only Rupiah**: Kolom `amount` bertipe `INTEGER NOT NULL CHECK(amount > 0)`. Tidak pernah menggunakan `REAL`/`DOUBLE` untuk nominal Rupiah.
2. **Soft Deletion (Tombstones)**: Penghapusan transaksi dan kategori mengisi kolom `deleted_at` (epoch ms) dan menaikkan `version` agar catatan yang sudah dihapus tidak pernah muncul kembali saat sinkronisasi.
3. **Atomic Batch Operations**: Setiap operasi multi-tabel (seperti simpan transaksi + antrean sinkronisasi, impor batch spreadsheet, atau pemindahan kategori saat hapus) dijalankan dalam satu transaksi SQLite (`BEGIN TRANSACTION` ... `COMMIT`).

## Daftar Tabel

### 1. `users`
Menyimpan profil ringkas pengguna yang sedang/pernah login.

| Kolom | Tipe | Keterangan |
|---|---|---|
| `uid` | `TEXT PRIMARY KEY` | Firebase Auth UID |
| `email` | `TEXT NOT NULL` | Email akun |
| `display_name` | `TEXT` | Nama tampilan (opsional) |
| `last_sync_at` | `INTEGER` | Epoch ms sinkronisasi terakhir |
| `created_at` | `INTEGER NOT NULL` | Epoch ms |
| `updated_at` | `INTEGER NOT NULL` | Epoch ms |

### 2. `categories`
Menyimpan kategori pengeluaran dan pemasukan (16 kategori default otomatis di-*seed* pada instalasi pertama).

| Kolom | Tipe | Keterangan |
|---|---|---|
| `id` | `TEXT PRIMARY KEY` | ID kategori (`exp_*`, `inc_*`, atau UUID) |
| `user_id` | `TEXT` | Nullable untuk data lokal-only |
| `name` | `TEXT NOT NULL` | Nama kategori |
| `type` | `TEXT NOT NULL` | `'income'` atau `'expense'` |
| `icon_key` | `TEXT NOT NULL` | Kunci ikon Material di `IconRegistry` |
| `color_value` | `INTEGER NOT NULL` | Nilai warna ARGB 32-bit |
| `is_default` | `INTEGER NOT NULL` | `1` untuk bawaan, `0` untuk kustom |
| `version` | `INTEGER NOT NULL` | Versi sinkronisasi (mulai dari `1`) |
| `created_at` | `INTEGER NOT NULL` | Epoch ms |
| `updated_at` | `INTEGER NOT NULL` | Epoch ms |
| `deleted_at` | `INTEGER` | Nullable tombstone |
| `sync_status` | `TEXT NOT NULL` | `'local'`, `'pending'`, `'synced'`, `'failed'` |

### 3. `transactions`
Tabel inti seluruh catatan pemasukan dan pengeluaran.

| Kolom | Tipe | Keterangan |
|---|---|---|
| `id` | `TEXT PRIMARY KEY` | UUID v4 |
| `user_id` | `TEXT` | Nullable untuk data lokal-only |
| `title` | `TEXT NOT NULL` | Judul / deskripsi utama |
| `description` | `TEXT` | Deskripsi tambahan |
| `amount` | `INTEGER NOT NULL` | Nominal IDR (`> 0`) |
| `type` | `TEXT NOT NULL` | `'income'` atau `'expense'` |
| `category_id` | `TEXT NOT NULL` | FK ke `categories(id)` |
| `transaction_date` | `INTEGER NOT NULL` | Epoch ms tanggal transaksi |
| `payment_method` | `TEXT` | Opsional (Tunai, QRIS, Transfer Bank, dll.) |
| `notes` | `TEXT` | Catatan opsional |
| `import_fingerprint` | `TEXT` | SHA-256 deterministik untuk pencegahan duplikat impor |
| `version` | `INTEGER NOT NULL` | Versi inkremental untuk resolusi konflik |
| `created_at` | `INTEGER NOT NULL` | Epoch ms |
| `updated_at` | `INTEGER NOT NULL` | Epoch ms |
| `deleted_at` | `INTEGER` | Nullable tombstone |
| `sync_status` | `TEXT NOT NULL` | `'local'`, `'pending'`, `'synced'`, `'failed'` |

### 4. `sync_queue`
Antrean sinkronisasi lokal untuk melacak entitas yang belum terunggah ke Firestore beserta `retry_count` dan `last_error`.

### 5. `app_settings`
Pasangan `key`/`value` pengaturan lokal (`theme_mode`, `use_dynamic_color`, `currency`, `locale`, `auto_sync`, `last_sync_at`).

### 6. `import_history`
Catatan audit setiap sesi impor spreadsheet (`file_name`, `sheet_name`, `file_format`, `total_rows`, `imported_rows`, `duplicate_rows`, `rejected_rows`, `status`, `error_summary`, `created_at`).

## Indeks

- `idx_tx_date` (`transactions(transaction_date DESC)`) — mempercepat riwayat & paginasi
- `idx_tx_type_date` (`transactions(type, transaction_date DESC)`) — mempercepat laporan & ringkasan dashboard
- `idx_tx_category` (`transactions(category_id)`) — mempercepat breakdown kategori & pengecekan referensi hapus
- `idx_tx_deleted` (`transactions(deleted_at)`) — mempercepat filter data aktif
- `idx_tx_sync` (`transactions(sync_status)`) — mempercepat pengambilan data pending sync
- `idx_tx_fingerprint` (`transactions(import_fingerprint)`) — mempercepat deteksi duplikat impor
- `idx_cat_type` (`categories(type, deleted_at)`)
- `idx_sync_queue_entity` (`UNIQUE(entity_type, entity_id)`)
