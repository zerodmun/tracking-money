# Panduan Impor & Ekspor Spreadsheet — Tracking-Money

Tracking-Money mendukung migrasi data keuangan historis dari **Google Sheets**, **Microsoft Excel (`.xlsx`)**, dan **CSV (`.csv`)** secara penuh tanpa koneksi internet.

## Ekspor dari Google Sheets

1. Buka spreadsheet keuangan Anda di Google Sheets.
2. Pilih **File → Download → Microsoft Excel (.xlsx)** (direkomendasikan untuk banyak sheet) atau **Comma Separated Values (.csv)**.
3. Pindahkan file ke HP Android (atau simpan di Google Drive lalu pilih lewat pemilih file Android).

## Format Kolom yang Didukung

Anda dapat menggunakan **dua format populer**:

### Format A — Kolom Pemasukan & Pengeluaran Terpisah
| Tanggal | Keterangan | Kategori | Pemasukan | Pengeluaran | Catatan |
|---|---|---|---|---|---|
| 01/12/2026 | Gaji Bulanan | Salary | 10000000 | 0 | Transfer bank |
| 02/12/2026 | Makan Siang | Food & Beverage | 0 | 45000 | Warteg |

### Format B — Kolom Nominal Tunggal + Tipe Transaksi
| Tanggal | Keterangan | Kategori | Tipe | Nominal | Catatan |
|---|---|---|---|---|---|
| 2026-12-01 | Gaji Bulanan | Salary | Pemasukan | Rp 10.000.000 | Transfer |
| 2026-12-02 | Bensin Motor | Transportation | Pengeluaran | 35.000 | Pertalite |

## Alur Impor di Aplikasi

1. Buka **Home → ikon Impor Spreadsheet** atau **Pengaturan → Impor Spreadsheet (XLSX / CSV)**.
2. Pilih file `.xlsx` atau `.csv` melalui Android Storage Access Framework.
3. Jika file `.xlsx` memiliki banyak worksheet, pilih sheet yang ingin diimpor (Anda dapat mengimpor beberapa sheet secara bergantian).
4. Periksa **Pemetaan Kolom** (sistem otomatis menebak header umum Bahasa Indonesia & Inggris).
5. Ketuk **Validasi & Pratinjau Data** untuk melihat:
   - Jumlah baris **Valid** beserta pratinjau.
   - Jumlah baris **Duplikat** yang otomatis dilewati.
   - Daftar baris **Ditolak** beserta nomor baris dan alasan penolakan (tanggal kosong/tidak valid, deskripsi kosong, nominal nol/negatif/tidak valid, atau tipe tidak dikenal).
6. Ketuk **Impor Transaksi Valid** dan konfirmasi dialog penyimpanan. Semua baris valid disimpan atomik dalam satu transaksi SQLite.

## Pencegahan Duplikat Deterministik

Setiap baris valid menghasilkan sidik jari SHA-256 (`import_fingerprint`) dari kombinasi:
`yyyy-MM-dd | type | amount | normalized_title | categoryId | occurrenceIndex`

Dengan cara ini:
- Dua pembelian identik yang sah di hari yang sama dalam satu sheet tetap tersimpan (`occurrenceIndex = 0` dan `1`).
- Mengimpor ulang file yang sama tidak akan menduplikasi data yang sudah ada.
- Data lama di SQLite tidak pernah ditimpa tanpa konfirmasi.

## Ekspor Laporan

Dari menu **Laporan → ikon Unduh** atau **Pengaturan**, Anda dapat mengekspor laporan harian, mingguan, bulanan, tahunan, kustom, atau seluruh transaksi ke format `.xlsx` maupun `.csv` (Simpan ke perangkat atau Bagikan via aplikasi lain).
