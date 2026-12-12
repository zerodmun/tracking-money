import 'package:flutter/material.dart';

/// Lightweight bilingual helper (Indonesian & English) with zero extra dependencies.
class AppStrings {
  final bool isEnglish;

  const AppStrings._(this.isEnglish);

  static AppStrings of(BuildContext context) {
    final code = Localizations.localeOf(context).languageCode.toLowerCase();
    return AppStrings._(code == 'en');
  }

  // Navigation
  String get navHome => 'Home';
  String get navTransactions => isEnglish ? 'Transactions' : 'Transaksi';
  String get navReports => isEnglish ? 'Reports' : 'Laporan';
  String get navCategories => isEnglish ? 'Categories' : 'Kategori';
  String get navSettings => isEnglish ? 'Settings' : 'Pengaturan';
  String get fabAdd => isEnglish ? 'Add' : 'Catat';

  // Settings Hub
  String get settingsTitle => isEnglish ? 'Settings' : 'Pengaturan';
  String get menuAccount => isEnglish ? 'Account' : 'Akun';
  String get menuAccountSub => isEnglish
      ? 'Cloud account, sync status & sign out'
      : 'Akun cloud, status sinkronisasi & keluar';
  String get menuData => isEnglish ? 'Data' : 'Data';
  String get menuDataSub => isEnglish
      ? 'Import & export Excel (XLSX) and CSV'
      : 'Impor & ekspor Excel (XLSX) dan CSV';
  String get menuAppearance => isEnglish ? 'Appearance' : 'Tampilan';
  String get menuAppearanceSub => isEnglish
      ? 'Theme, Material You colors & language'
      : 'Tema, warna Material You & bahasa';
  String get menuInfo => isEnglish ? 'Information' : 'Informasi';
  String get menuInfoSub => isEnglish
      ? 'Currency, local storage & app version'
      : 'Mata uang, penyimpanan lokal & versi aplikasi';

  // Account Sub-page
  String get accountStatusConnected =>
      isEnglish ? 'Connected Account' : 'Akun Terhubung';
  String get accountStatusOffline =>
      isEnglish ? 'Offline Mode (Local)' : 'Mode Offline (Lokal)';
  String get pendingSyncLabel =>
      isEnglish ? 'Pending sync' : 'Menunggu sinkron';
  String get lastSyncLabel => isEnglish ? 'Last sync' : 'Terakhir';
  String get syncNow => isEnglish ? 'Sync Now' : 'Sinkronkan Sekarang';
  String get syncNowSub => isEnglish
      ? 'Upload local changes & download cloud updates'
      : 'Unggah perubahan lokal & ambil pembaruan';
  String get autoSync => isEnglish ? 'Auto Sync' : 'Sinkronisasi Otomatis';
  String get autoSyncSub => isEnglish
      ? 'Automatically sync when device is online'
      : 'Sinkronkan otomatis saat perangkat online';
  String get signOut => isEnglish ? 'Sign Out' : 'Keluar Akun';
  String get signOutDialogTitle =>
      isEnglish ? 'Sign out of Cloud Account?' : 'Keluar dari Akun Cloud?';
  String get signOutDialogBody => isEnglish
      ? 'Local cache on this device will be cleared so switching accounts stays clean. All synced data remains safely stored in Cloud Firestore.'
      : 'Cache lokal di perangkat akan dibersihkan agar tidak tercampur saat ganti akun. Semua data yang sudah tersinkron tetap aman di Cloud Firestore.';
  String get cancel => isEnglish ? 'Cancel' : 'Batal';
  String get signIn => isEnglish ? 'Sign In' : 'Masuk';

  // Data Sub-page
  String get importSpreadsheet =>
      isEnglish ? 'Import Spreadsheet (XLSX / CSV)' : 'Impor Spreadsheet (XLSX / CSV)';
  String get importSpreadsheetSub => isEnglish
      ? 'Import records from Google Sheets or Excel'
      : 'Pindahkan catatan dari Google Sheets atau Excel';
  String get exportAllXlsx => isEnglish
      ? 'Export All Transactions (.xlsx)'
      : 'Ekspor Semua Transaksi (.xlsx)';
  String get exportAllXlsxSub => isEnglish
      ? 'Save full backup in Excel format'
      : 'Simpan cadangan lengkap dalam format Excel';
  String get exportAllCsv => isEnglish
      ? 'Export All Transactions (.csv)'
      : 'Ekspor Semua Transaksi (.csv)';
  String get exportAllCsvSub => isEnglish
      ? 'Compatible with Google Sheets & Excel'
      : 'Kompatibel dengan Google Sheets & Excel';

  // Appearance Sub-page
  String get appTheme => isEnglish ? 'App Theme' : 'Tema Aplikasi';
  String get themeSystem => isEnglish ? 'System' : 'Sistem';
  String get themeLight => isEnglish ? 'Light' : 'Terang';
  String get themeDark => isEnglish ? 'Dark' : 'Gelap';
  String get dynamicColor =>
      isEnglish ? 'Material You Dynamic Color' : 'Warna Dinamis Material You';
  String get dynamicColorSub => isEnglish
      ? 'Follow Android 12+ wallpaper colors'
      : 'Ikuti warna wallpaper Android 12+';
  String get language => isEnglish ? 'Language' : 'Bahasa';
  String get languageSub => isEnglish
      ? 'Follow system language or choose manually'
      : 'Ikuti bahasa sistem atau pilih manual';
  String get langSystem => isEnglish ? 'Follow System' : 'Ikuti Sistem';
  String get langIndonesian => 'Indonesia';
  String get langEnglish => 'English';

  // Information Sub-page
  String get currencyLocale =>
      isEnglish ? 'Currency & Format' : 'Mata Uang & Format';
  String get currencyLocaleSub => isEnglish
      ? 'Indonesian Rupiah (IDR) • Week Monday–Sunday'
      : 'Indonesian Rupiah (IDR) • Minggu Senin–Minggu';
  String get primaryStorage =>
      isEnglish ? 'Primary Storage' : 'Penyimpanan Utama';
  String get appVersionSub =>
      isEnglish ? 'Version 1.0.0 • Android Only' : 'Versi 1.0.0 • Android Only';
}
