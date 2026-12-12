# Tracking-Money

**Tracking-Money** adalah aplikasi manajemen keuangan pribadi **offline-first khusus Android** yang dibangun menggunakan Flutter, Dart, Material Design 3 (Material You), SQLite bawaan Android, import/export spreadsheet (XLSX & CSV), serta sinkronisasi cloud opsional menggunakan Firebase Authentication dan Cloud Firestore.

## Fitur Utama

- **Android-Only & Ringan**: Menggunakan SQLite bawaan OS Android (`android.database.sqlite.SQLiteDatabase`), Android Storage Access Framework (SAF) untuk pilih/simpan file, dan `CustomPainter` ringan untuk seluruh grafik tanpa dependensi berat.
- **Offline-First**: SQLite adalah sumber kebenaran utama (*source of truth*). Tambah, edit, hapus transaksi, laporan keuangan, hingga impor/ekspor spreadsheet berjalan penuh tanpa internet.
- **Mata Uang & Lokal Indonesia**: Penyimpanan nominal berbasis integer (`int`) untuk Rupiah (IDR), format tanggal `dd MMMM yyyy`, lokal `id_ID`, dan definisi minggu **Senin – Minggu**.
- **Dashboard Komprehensif**: Kartu total saldo, ringkasan pengeluaran (Hari Ini, Minggu Ini, Bulan Ini, Tahun Ini), grafik Pemasukan vs Pengeluaran, Donut kategori bulanan, tren harian mingguan, tren bulanan tahunan, dan daftar transaksi terbaru.
- **Manajemen Transaksi**: Formulir intuitif dengan validasi ketat, riwayat transaksi berpaginasi (*lazy loading*), pencarian, filter tanggal/kategori/tipe, pengurutan, dan *soft delete* (*tombstone*) untuk sinkronisasi yang aman.
- **Manajemen Kategori**: 10 kategori pengeluaran & 6 kategori pemasukan bawaan, tambah/edit/hapus kategori dengan pemilihan ikon Material & warna, serta pemindahan (*reassignment*) transaksi wajib saat menghapus kategori aktif.
- **Laporan Keuangan Deterministik**: Laporan Harian, Mingguan (Senin–Minggu), Bulanan (lengkap dengan perbandingan bulan sebelumnya), Tahunan (perbandingan 12 bulan), dan Kustom (rentang tanggal, tipe, kategori).
- **Impor & Ekspor Spreadsheet**: Mendukung `.xlsx`, `.csv`, dan file hasil ekspor Google Sheets lengkap dengan pemetaan kolom, pratinjau, validasi baris, deteksi duplikat deterministik berbasis SHA-256, serta ekspor laporan ke `.xlsx`/`.csv`.
- **Cloud Backup Opsional (Firebase)**: Registrasi/login email, reset kata sandi, alur penautan data lokal ke akun cloud, logout tanpa menghapus data lokal, dan resolusi konflik berbasis `version`, `updatedAt`, dan `deletedAt`.

## Arsitektur Kode Sumber

```text
lib/
  main.dart
  app.dart
  core/           # Konstanta, tema Material 3 + Material You, formatter IDR & tanggal, ikon
  data/           # Driver & skema SQLite, model, repository, parser/exporter XLSX/CSV, Firestore
  domain/         # Entitas laporan & impor, ReportCalculator, SpreadsheetValidator, SyncConflictResolver
  features/       # Modul fitur: dashboard, transactions, categories, reports, imports, settings, authentication, synchronization
  shared/widgets/ # Widget empty state & grafik CustomPainter ringan
android/
  app/src/main/kotlin/com/trackingmoney/app/
    MainActivity.kt
    SqliteBridge.kt  # Bridge SQLite native Android (background executor + transaksi atomik)
    FileBridge.kt    # Bridge Storage Access Framework (pick/save/share .xlsx & .csv)
```

## Panduan Build di macOS (Tanpa Emulator)

### Prasyarat
- Flutter SDK (stable) & Dart SDK
- Android SDK & Platform Tools (`adb`)
- Java JDK 17+
- Perangkat Android fisik dengan **USB Debugging** aktif

### Menjalankan & Membangun APK

> **Catatan JDK di macOS**: Jika sistem memakai JDK 26 sebagai default, arahkan `JAVA_HOME` ke OpenJDK 21 (atau 17) agar `jlink` AGP berjalan lancar:
> ```bash
> export JAVA_HOME=/opt/homebrew/opt/openjdk@21/libexec/openjdk.jdk/Contents/Home
> ```

```bash
# 1. Ambil dependensi
flutter pub get

# 2. Jalankan analisis statis & pengujian unit/widget
flutter analyze
flutter test

# 3. Build Debug APK
flutter build apk --debug

# 4. Build Release APK (dengan R8 & resource shrinking)
flutter build apk --release

# 5. Build Split APK per ABI (ukuran paling kecil untuk perangkat target)
flutter build apk --release --split-per-abi
```

### Pemasangan ke HP Android Fisik via USB Debugging

```bash
# Pastikan perangkat terdeteksi
adb devices

# Pasang Release APK
adb install -r build/app/outputs/flutter-apk/app-release.apk

# Atau pasang khusus perangkat arm64-v8a (mayoritas HP Android modern)
adb install -r build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
```

## Dokumentasi Lanjutan

- [Skema Database SQLite](docs/DATABASE_SCHEMA.md)
- [Panduan Setup Firebase (Android-Only)](docs/FIREBASE_SETUP.md)
- [Aturan Keamanan Cloud Firestore](firestore.rules)
- [Panduan Impor & Ekspor Spreadsheet](docs/SPREADSHEET_IMPORT.md)
- [Laporan Pengujian & Ukuran APK](docs/TESTING_REPORT.md)
