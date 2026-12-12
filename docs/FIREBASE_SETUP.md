# Panduan Setup Firebase (Android-Only) — Tracking-Money

Tracking-Money dapat digunakan **100% secara offline** tanpa akun Firebase. Jika Anda ingin mengaktifkan autentikasi email dan pencadangan/sinkronisasi Cloud Firestore, ikuti langkah berikut khusus untuk aplikasi Android (`com.trackingmoney.app`).

## 1. Buat Proyek Firebase

1. Buka [Firebase Console](https://console.firebase.google.com/) dan buat proyek baru (misalnya `tracking-money`).
2. Tambahkan aplikasi **Android** dengan package name:
   ```text
   com.trackingmoney.app
   ```
3. Unduh file `google-services.json` dan letakkan di:
   ```text
   android/app/google-services.json
   ```
   > **Keamanan**: Jangan pernah memasukkan kredensial *Firebase Service Account* (`*.json` admin SDK) ke dalam aplikasi Android.

## 2. Aktifkan Plugin Google Services di Gradle

Tambahkan plugin `com.google.gms.google-services` pada blok `plugins { ... }` di `android/settings.gradle.kts`:

```kotlin
id("com.google.gms.google-services") version "4.4.2" apply false
```

File `android/app/build.gradle.kts` sudah dikonfigurasi untuk menerapkan `com.google.gms.google-services` secara otomatis ketika `android/app/google-services.json` tersedia.

## 3. Aktifkan Firebase Authentication

1. Di Firebase Console, buka **Authentication → Sign-in method**.
2. Aktifkan penyedia **Email/Password**.

## 4. Aktifkan Cloud Firestore & Terapkan Security Rules

1. Buka **Firestore Database → Create database** (pilih region terdekat, misalnya `asia-southeast2` Jakarta).
2. Salin isi file [`firestore.rules`](../firestore.rules) ke tab **Rules** di Firebase Console lalu klik **Publish**.

Struktur koleksi Firestore yang digunakan:

- `users/{uid}/transactions/{transactionId}`
- `users/{uid}/categories/{categoryId}`
- `users/{uid}/settings/preferences`

Aturan keamanan memverifikasi `request.auth.uid == uid`, validasi tipe integer positif pada `amount`, serta melarang `delete` fisik agar *soft-delete tombstone* (`deletedAt`) selalu terjaga di semua perangkat.

## 5. Mekanisme Resolusi Konflik

Sinkronisasi menggunakan `SyncConflictResolver`:
1. Jika `version`, `updatedAt`, dan `deletedAt` identik → diabaikan (mencegah *infinite sync loop*).
2. `version` lebih tinggi menang.
3. Jika `version` sama, `updatedAt` lebih baru menang.
4. Jika keduanya sama dan salah satu berstatus *soft-delete* (`deletedAt != null`), status hapus menang agar transaksi yang dihapus tidak muncul kembali.
