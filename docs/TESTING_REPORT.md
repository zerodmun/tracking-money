# Laporan Pengujian & Ukuran APK — Tracking-Money

Tanggal: 11 Desember 2026  
Lingkungan Build: macOS (arm64), Flutter 3.47.8 (stable), Dart 3.13.7, Android SDK 37.0.0, OpenJDK 21.0.13.

## 1. Analisis Statis

```bash
flutter analyze
```

- **Hasil**: `No issues found!` (0 error, 0 warning, 0 info).

## 2. Pengujian Unit & Widget (`flutter test`)

Seluruh **15 pengujian** berjalan dan **LULUS (15/15 passed)** dalam ~5 detik menggunakan driver SQLite nyata (`libsqlite3.dylib` via FFI) untuk memverifikasi skema, indeks, transaksi atomik, dan persistensi antar-restart.

| Suite | Cakupan Pengujian | Status |
|---|---|---|
| `test/unit/report_calculator_test.dart` | Format & parsing Rupiah berbasis integer (`int`), definisi minggu Senin–Minggu, kalkulasi saldo/pemasukan/pengeluaran, dedup ID & abaikan *soft-delete*, laporan Harian, Mingguan (7 hari), Bulanan + perbandingan bulan sebelumnya, Tahunan (12 bulan), breakdown kategori | LULUS |
| `test/unit/spreadsheet_import_export_test.dart` | Parsing CSV, auto-mapping kolom, validasi baris (tolak tanggal kosong, deskripsi kosong, nominal 0), deteksi duplikat SHA-256 saat impor ulang, round-trip ekspor `.xlsx` → impor ulang `.xlsx` | LULUS |
| `test/unit/sync_and_database_test.dart` | Resolusi konflik (`version`, `updatedAt`, *tombstone* `deletedAt`), persistensi transaksi offline melintasi restart SQLite, seeding 16 kategori bawaan, penautan akun lokal → sinkronisasi dua arah saat online kembali, penghapusan kategori dengan pemindahan transaksi (*reassignment*) | LULUS |
| `test/widget/app_widgets_test.dart` | Render Dashboard & 5 tab `NavigationBar`, validasi & simpan form transaksi, verifikasi riwayat transaksi, perpindahan filter Laporan (Mingguan/Tahunan), pratinjau valid & baris ditolak pada Import Wizard | LULUS |

## 3. Hasil Build & Ukuran APK Terukur

Konfigurasi optimasi aktif pada build release:
- R8 code shrinking (`isMinifyEnabled = true`)
- Resource shrinking (`isShrinkResources = true`)
- Tree-shaking font Material Icons (**1,645,184 B → 15,628 B**, pengurangan **99,1%**)
- Tanpa dependensi NDK/JNI (`connectivity_plus 6.1.5`), tanpa library chart/excel pihak ketiga yang berat, tanpa plugin non-Android.

| Artefak APK | Lokasi | Ukuran Terukur |
|---|---|---|
| Release Split `armeabi-v7a` | `build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk` | **19.3 MB** |
| Release Split `arm64-v8a` *(rekomendasi HP modern)* | `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` | **21.5 MB** |
| Release Split `x86_64` | `build/app/outputs/flutter-apk/app-x86_64-release.apk` | **23.1 MB** |
| Release Universal (3 ABI) | `build/app/outputs/flutter-apk/app-release.apk` | **59.2 MB** |
| Debug APK | `build/app/outputs/flutter-apk/app-debug.apk` | **154 MB** |

## 4. Catatan Verifikasi Lapangan yang Belum Dijalankan

1. **Pemasangan di HP Android Fisik**: Saat pengujian dilakukan, `adb devices` tidak mendeteksi perangkat Android yang terhubung lewat USB. Setelah HP Android dihubungkan dengan USB Debugging aktif, jalankan:
   ```bash
   adb install -r build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
   ```
2. **Firebase Live Cloud Sync**: Logika autentikasi, antrean sinkronisasi, dan resolusi konflik telah diuji melalui unit test dengan *fake remote datasource*. Pengujian langsung terhadap server Firebase Authentication & Cloud Firestore memerlukan penambahan `android/app/google-services.json` milik proyek Firebase Anda (lihat [`docs/FIREBASE_SETUP.md`](FIREBASE_SETUP.md)).
