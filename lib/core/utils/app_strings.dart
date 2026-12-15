import 'package:flutter/material.dart';
import '../../data/models/category_model.dart';

/// Complete bilingual helper (Indonesian & English) with zero extra dependencies.
class AppStrings {
  final bool isEnglish;

  const AppStrings._(this.isEnglish);

  static AppStrings of(BuildContext context) {
    final code = Localizations.localeOf(context).languageCode.toLowerCase();
    return AppStrings._(code == 'en');
  }

  String get localeTag => isEnglish ? 'en_US' : 'id_ID';

  // Common
  String get cancel => isEnglish ? 'Cancel' : 'Batal';
  String get delete => isEnglish ? 'Delete' : 'Hapus';
  String get edit => isEnglish ? 'Edit' : 'Edit';
  String get save => isEnglish ? 'Save' : 'Simpan';
  String get apply => isEnglish ? 'Apply' : 'Terapkan';
  String get reset => isEnglish ? 'Reset' : 'Reset';
  String get all => isEnglish ? 'All' : 'Semua';
  String get income => isEnglish ? 'Income' : 'Pemasukan';
  String get expense => isEnglish ? 'Expense' : 'Pengeluaran';
  String get incomeShort => isEnglish ? 'In' : 'Masuk';
  String get expenseShort => isEnglish ? 'Out' : 'Keluar';
  String get category => isEnglish ? 'Category' : 'Kategori';
  String get other => isEnglish ? 'Other' : 'Lainnya';
  String get pending => isEnglish ? 'Pending' : 'Tertunda';
  String get defaultUserName => isEnglish ? 'User' : 'Pengguna';

  // Navigation & App Shell
  String get navHome => isEnglish ? 'Home' : 'Beranda';
  String get navTransactions => isEnglish ? 'Transactions' : 'Transaksi';
  String get navReports => isEnglish ? 'Reports' : 'Laporan';
  String get navCategories => isEnglish ? 'Categories' : 'Kategori';
  String get navSettings => isEnglish ? 'Settings' : 'Pengaturan';
  String get fabAdd => isEnglish ? 'Add' : 'Catat';
  String get pressBackAgainToExit => isEnglish
      ? 'Press or swipe back once more to exit'
      : 'Tekan / swipe kembali sekali lagi untuk keluar';

  // Dashboard
  String get welcomeGreeting => isEnglish ? 'Welcome,' : 'Selamat Datang,';
  String get totalBalance => isEnglish ? 'Total Balance' : 'Total Saldo';
  String get totalIncome => isEnglish ? 'Total Income' : 'Total Pemasukan';
  String get totalExpense => isEnglish ? 'Total Expense' : 'Total Pengeluaran';
  String get filterBalanceTooltip =>
      isEnglish ? 'Filter balance period' : 'Filter periode saldo';
  String get filterMonthly => isEnglish ? 'Monthly' : 'Per Bulan';
  String get filterYearly => isEnglish ? 'Yearly' : 'Per Tahun';
  String get today => isEnglish ? 'Today' : 'Hari Ini';
  String get thisWeek => isEnglish ? 'This Week' : 'Minggu Ini';
  String get thisMonth => isEnglish ? 'This Month' : 'Bulan Ini';
  String get thisYear => isEnglish ? 'This Year' : 'Tahun Ini';
  String get incomeVsExpense =>
      isEnglish ? 'Income vs Expense' : 'Pemasukan vs Pengeluaran';
  String get expenseByCategoryThisMonth => isEnglish
      ? 'Expenses by Category (This Month)'
      : 'Pengeluaran per Kategori (Bulan Ini)';
  String get dailyExpenseTrendTitle => isEnglish
      ? 'Daily Expense Trend (Mon - Sun)'
      : 'Tren Pengeluaran Harian (Senin - Minggu)';
  String monthlyFinancialTrendTitle(int year) => isEnglish
      ? 'Monthly Financial Trend ($year)'
      : 'Tren Keuangan Bulanan ($year)';

  // Charts
  String get noCategoryDataForPeriod => isEnglish
      ? 'No category data for this period yet'
      : 'Belum ada data kategori pada periode ini';
  String get noActivityForRange => isEnglish
      ? 'No activity in this range yet'
      : 'Belum ada aktivitas pada rentang ini';

  /// Localizes chart axis day/month short labels produced by ReportCalculator.
  String localizeBucketLabel(String label) {
    if (!isEnglish) return label;
    return switch (label) {
      'Sen' => 'Mon',
      'Sel' => 'Tue',
      'Rab' => 'Wed',
      'Kam' => 'Thu',
      'Jum' => 'Fri',
      'Sab' => 'Sat',
      'Min' => 'Sun',
      'Mei' => 'May',
      'Agu' => 'Aug',
      'Okt' => 'Oct',
      'Des' => 'Dec',
      _ => label,
    };
  }

  /// Localizes default category names while preserving custom/renamed categories.
  String localizeCategoryName(CategoryModel? cat) {
    if (cat == null) return other;
    if (!isEnglish || !cat.isDefault) return cat.name;
    return switch (cat.id) {
      'exp_kebutuhan_pokok' when cat.name == 'Kebutuhan Pokok' => 'Basic Needs',
      'exp_aset' when cat.name == 'Aset' => 'Assets',
      'exp_perawatan' when cat.name == 'Perawatan' => 'Care & Maintenance',
      'exp_darurat' when cat.name == 'Darurat' => 'Emergency',
      'inc_pemasukan' when cat.name == 'Pemasukan' => 'Income',
      'inc_lainnya' when cat.name == 'Lainnya' => 'Others',
      _ => cat.name,
    };
  }

  /// Localizes category name by raw name when only CategoryBreakdownItem is available.
  String localizeDefaultCategoryLabel(String categoryId, String rawName) {
    if (!isEnglish) return rawName;
    return switch (categoryId) {
      'exp_kebutuhan_pokok' when rawName == 'Kebutuhan Pokok' => 'Basic Needs',
      'exp_aset' when rawName == 'Aset' => 'Assets',
      'exp_perawatan' when rawName == 'Perawatan' => 'Care & Maintenance',
      'exp_darurat' when rawName == 'Darurat' => 'Emergency',
      'inc_pemasukan' when rawName == 'Pemasukan' => 'Income',
      'inc_lainnya' when rawName == 'Lainnya' => 'Others',
      _ => rawName,
    };
  }

  /// Localizes built-in payment method labels while keeping stored DB values intact.
  String localizePaymentMethod(String method) {
    if (!isEnglish) return method;
    return switch (method) {
      'Tunai' => 'Cash',
      'Transfer Bank' => 'Bank Transfer',
      'QRIS' => 'QRIS',
      'E-Wallet' => 'E-Wallet',
      'Kartu Debit' => 'Debit Card',
      'Kartu Kredit' => 'Credit Card',
      'Lainnya' => 'Other',
      _ => method,
    };
  }

  // Transactions Page
  String get filterAndSort => isEnglish ? 'Filter & Sort' : 'Filter & Urutkan';
  String get filterAndSortTitle => isEnglish ? 'Filter & Sort' : 'Filter & Urutan';
  String get searchTransactionsHint => isEnglish
      ? 'Search description or notes...'
      : 'Cari deskripsi atau catatan...';
  String get noMatchingTransactions => isEnglish
      ? 'No matching transactions'
      : 'Tidak ada transaksi yang cocok';
  String get noTransactionsYet => isEnglish
      ? 'No transaction history yet'
      : 'Belum ada riwayat transaksi';
  String get adjustSearchOrFilter => isEnglish
      ? 'Adjust your search keywords or filters to view other transactions.'
      : 'Ubah kata kunci pencarian atau filter untuk melihat transaksi lainnya.';
  String get tapPlusToRecord => isEnglish
      ? 'Tap the + button to start recording your finances offline.'
      : 'Tap tombol + untuk mulai mencatat keuanganmu secara offline.';
  String get resetFilter => isEnglish ? 'Reset Filter' : 'Reset Filter';
  String get addTransaction => isEnglish ? 'Add Transaction' : 'Tambah Transaksi';
  String get editTransaction => isEnglish ? 'Edit Transaction' : 'Edit Transaksi';
  String get deleteTransactionTooltip =>
      isEnglish ? 'Delete transaction' : 'Hapus transaksi';
  String get deleteTransactionTitle =>
      isEnglish ? 'Delete Transaction?' : 'Hapus Transaksi?';
  String get deleteTransactionConfirm => isEnglish
      ? 'This transaction will be removed from your history.'
      : 'Transaksi ini akan dihapus dari riwayat.';
  String get deleteTransactionSyncConfirm => isEnglish
      ? 'This transaction will be removed from the list and will not reappear after sync.'
      : 'Transaksi ini akan dihapus dari daftar dan tidak akan muncul lagi setelah sinkronisasi.';
  String get sortBy => isEnglish ? 'Sort by' : 'Urutkan';
  String get sortDateNewest => isEnglish ? 'Newest Date' : 'Tanggal Terbaru';
  String get sortDateOldest => isEnglish ? 'Oldest Date' : 'Tanggal Terlama';
  String get sortAmountHighest => isEnglish ? 'Highest Amount' : 'Nominal Terbesar';
  String get sortAmountLowest => isEnglish ? 'Lowest Amount' : 'Nominal Terkecil';
  String get dateRange => isEnglish ? 'Date Range' : 'Rentang Tanggal';
  String get fromDate => isEnglish ? 'From Date' : 'Dari Tanggal';
  String get toDate => isEnglish ? 'To Date' : 'Sampai Tanggal';
  String get allCategories => isEnglish ? 'All Categories' : 'Semua Kategori';

  // Transaction Form
  String get amountIdrLabel => isEnglish ? 'Amount (IDR)' : 'Nominal (IDR)';
  String get amountRequired =>
      isEnglish ? 'Amount is required' : 'Nominal wajib diisi';
  String get amountMustBePositive => isEnglish
      ? 'Amount must be greater than Rp 0'
      : 'Nominal harus lebih besar dari Rp 0';
  String get descriptionLabel =>
      isEnglish ? 'Description' : 'Deskripsi / Keterangan';
  String get descriptionHint => isEnglish
      ? 'e.g. Lunch, Monthly salary, Fuel'
      : 'Contoh: Makan siang, Gaji bulanan, Bensin';
  String get descriptionRequired => isEnglish
      ? 'Transaction description is required'
      : 'Deskripsi transaksi wajib diisi';
  String get transactionDateLabel =>
      isEnglish ? 'Transaction Date' : 'Tanggal Transaksi';
  String get noCategoryForType => isEnglish
      ? 'No categories available for this type.'
      : 'Belum ada kategori untuk tipe ini.';
  String get paymentMethodOptional => isEnglish
      ? 'Payment Method (Optional)'
      : 'Metode Pembayaran (Opsional)';
  String get notesOptional =>
      isEnglish ? 'Notes (Optional)' : 'Catatan (Opsional)';
  String get notesHint => isEnglish
      ? 'Add extra details if needed'
      : 'Tambahkan detail tambahan jika diperlukan';
  String get saveChanges => isEnglish ? 'Save Changes' : 'Simpan Perubahan';
  String get saveTransaction =>
      isEnglish ? 'Save Transaction' : 'Simpan Transaksi';
  String get selectCategoryFirst => isEnglish
      ? 'Please select a category first.'
      : 'Pilih kategori terlebih dahulu.';
  String failedToSave(Object error) =>
      isEnglish ? 'Failed to save: $error' : 'Gagal menyimpan: $error';

  // Reports Page
  String get financialReportsTitle =>
      isEnglish ? 'Financial Reports' : 'Laporan Keuangan';
  String get exportReportTooltip =>
      isEnglish ? 'Export Report' : 'Ekspor Laporan';
  String get saveReportXlsx =>
      isEnglish ? 'Save Report (.xlsx)' : 'Simpan Laporan (.xlsx)';
  String get saveReportCsv =>
      isEnglish ? 'Save Report (.csv)' : 'Simpan Laporan (.csv)';
  String get shareReportXlsx =>
      isEnglish ? 'Share Report (.xlsx)' : 'Bagikan Laporan (.xlsx)';
  String get shareReportCsv =>
      isEnglish ? 'Share Report (.csv)' : 'Bagikan Laporan (.csv)';
  String get periodDaily => isEnglish ? 'Daily' : 'Harian';
  String get periodWeekly => isEnglish ? 'Weekly' : 'Mingguan';
  String get periodMonthly => isEnglish ? 'Monthly' : 'Bulanan';
  String get periodYearly => isEnglish ? 'Yearly' : 'Tahunan';
  String get periodCustom => isEnglish ? 'Custom' : 'Kustom';
  String yearLabel(int year) => isEnglish ? 'Year $year' : 'Tahun $year';
  String get reportNotAvailable =>
      isEnglish ? 'Report not available yet' : 'Laporan belum tersedia';
  String get pullDownToReload =>
      isEnglish ? 'Pull down to reload.' : 'Tarik ke bawah untuk memuat ulang.';
  String get netCashFlow => isEnglish ? 'Net Cash Flow' : 'Arus Kas Bersih';
  String get prevMonthComparison => isEnglish
      ? 'Comparison with Previous Month'
      : 'Perbandingan dengan Bulan Sebelumnya';
  String get chartWeeklyTitle => isEnglish
      ? 'Daily Comparison (Mon - Sun)'
      : 'Perbandingan Harian (Senin - Minggu)';
  String get chartMonthlyTitle =>
      isEnglish ? 'Daily Trend This Month' : 'Tren Harian Bulan Ini';
  String get chartYearlyTitle => isEnglish
      ? 'Monthly Comparison (Jan - Dec)'
      : 'Perbandingan Bulanan (Jan - Des)';
  String get chartCustomTitle =>
      isEnglish ? 'Custom Period Trend' : 'Tren Periode Kustom';
  String get chartDailyTitle =>
      isEnglish ? 'Daily Summary' : 'Ringkasan Harian';
  String get expenseBreakdownTitle => isEnglish
      ? 'Expense Breakdown by Category'
      : 'Rincian Pengeluaran per Kategori';
  String transactionListCount(int count) =>
      isEnglish ? 'Transactions ($count)' : 'Daftar Transaksi ($count)';
  String get noTransactionsInPeriodTitle =>
      isEnglish ? 'No transactions' : 'Tidak ada transaksi';
  String get noTransactionsInPeriodSub => isEnglish
      ? 'No transactions found in the selected period.'
      : 'Belum ada transaksi pada periode yang dipilih.';
  String get typeLabel => isEnglish ? 'Type' : 'Tipe';
  String get allTypes => isEnglish ? 'All Types' : 'Semua Tipe';
  String exportSuccess(String result) => isEnglish
      ? 'Successfully exported: $result'
      : 'Berhasil mengekspor: $result';
  String exportFailed(Object error) =>
      isEnglish ? 'Failed to export: $error' : 'Gagal mengekspor: $error';

  // Categories Page
  String get addCategoryTooltip =>
      isEnglish ? 'Add Category' : 'Tambah Kategori';
  String get defaultCategorySub =>
      isEnglish ? 'Default category' : 'Kategori bawaan';
  String get customCategorySub =>
      isEnglish ? 'Custom category' : 'Kategori kustom';
  String get editCategory => isEnglish ? 'Edit Category' : 'Edit Kategori';
  String get newCategory => isEnglish ? 'New Category' : 'Kategori Baru';
  String get categoryNameLabel =>
      isEnglish ? 'Category Name' : 'Nama Kategori';
  String get categoryNameHint => isEnglish
      ? 'e.g. Coffee, Stock Investment'
      : 'Contoh: Kopi, Investasi Saham';
  String get pickColor => isEnglish ? 'Pick Color' : 'Pilih Warna';
  String get pickIcon => isEnglish ? 'Pick Icon' : 'Pilih Ikon';
  String get saveCategory => isEnglish ? 'Save Category' : 'Simpan Kategori';
  String get mustKeepOneCategory => isEnglish
      ? 'At least one category must remain for this type.'
      : 'Minimal harus tersisa satu kategori untuk tipe ini.';
  String deleteCategoryTitle(String name) =>
      isEnglish ? 'Delete "$name"?' : 'Hapus "$name"?';
  String categoryInUseWarning(int count) => isEnglish
      ? 'This category is still used by $count transactions. Choose a replacement category to keep your data safe:'
      : 'Kategori ini masih digunakan oleh $count transaksi. Pilih kategori pengganti agar data transaksi tetap aman:';
  String get moveToCategory =>
      isEnglish ? 'Move to Category' : 'Pindahkan ke Kategori';
  String get categoryUnused => isEnglish
      ? 'This category is not used by any transactions yet.'
      : 'Kategori ini belum digunakan oleh transaksi mana pun.';
  String categoriesSummary(int expenseCount, int incomeCount) => isEnglish
      ? '$expenseCount expense • $incomeCount income'
      : '$expenseCount pengeluaran • $incomeCount pemasukan';

  // Auth Page
  String get signUpTitle => isEnglish ? 'Create Account' : 'Daftar Akun';
  String get signInTitle => isEnglish ? 'Sign In' : 'Masuk Akun';
  String get authHeadlineAccent =>
      isEnglish ? 'Organized Finances ' : 'Keuangan Rapi ';
  String get authHeadlineSuffix =>
      isEnglish ? 'in One Place' : 'di Satu Tempat';
  String get authRegisterSubtitle => isEnglish
      ? 'Create an account to start recording & backing up your finances.'
      : 'Buat akun untuk mulai mencatat & mencadangkan keuanganmu.';
  String get authLoginSubtitle => isEnglish
      ? 'Sign in to start managing your income and expenses.'
      : 'Masuk untuk mulai mengelola pemasukan dan pengeluaranmu.';
  String get signUp => isEnglish ? 'Sign Up' : 'Daftar';
  String get emailLabel => 'Email';
  String get emailHint => isEnglish ? 'name@email.com' : 'nama@email.com';
  String get invalidEmail => isEnglish
      ? 'Enter a valid email address'
      : 'Masukkan alamat email yang valid';
  String get passwordLabel => isEnglish ? 'Password' : 'Kata Sandi';
  String get passwordMinLength => isEnglish
      ? 'Password must be at least 6 characters'
      : 'Kata sandi minimal 6 karakter';
  String get confirmPasswordLabel =>
      isEnglish ? 'Confirm Password' : 'Konfirmasi Kata Sandi';
  String get passwordMismatch => isEnglish
      ? 'Password confirmation does not match'
      : 'Konfirmasi kata sandi tidak cocok';
  String get signUpAndStart => isEnglish ? 'Sign Up & Start' : 'Daftar & Mulai';
  String get signInNow => isEnglish ? 'Sign In Now' : 'Masuk Sekarang';
  String get forgotPassword =>
      isEnglish ? 'Forgot password?' : 'Lupa kata sandi?';
  String get authOfflineNote => isEnglish
      ? 'Once signed in, the app works fully offline and syncs automatically when online.'
      : 'Setelah masuk, aplikasi tetap berjalan penuh secara offline & otomatis sinkron saat online.';
  String get enterEmailForReset => isEnglish
      ? 'Enter your email first to reset your password.'
      : 'Masukkan email terlebih dahulu untuk reset sandi.';
  String resetEmailSent(String email) => isEnglish
      ? 'Password reset email sent to $email.'
      : 'Email reset kata sandi dikirim ke $email.';

  // Import Wizard Page
  String get importWizardTitle =>
      isEnglish ? 'Import Spreadsheet' : 'Impor Spreadsheet';
  String get changeFile => isEnglish ? 'Change File' : 'Ganti File';
  String get importHeroTitle => isEnglish
      ? 'Import Data from Excel / CSV / Google Sheets'
      : 'Impor Data dari Excel / CSV / Google Sheets';
  String get importHeroBody => isEnglish
      ? 'Choose a .xlsx or .csv file. Existing data will not be overwritten, duplicates are detected automatically, and invalid rows are reported before saving.'
      : 'Pilih file .xlsx atau .csv. Data yang sudah ada tidak akan ditimpa, duplikat otomatis dideteksi, dan baris yang tidak valid akan dilaporkan sebelum disimpan.';
  String get chooseFileBtn =>
      isEnglish ? 'Choose File (.xlsx / .csv)' : 'Pilih File (.xlsx / .csv)';
  String get recentImportHistory =>
      isEnglish ? 'Recent Import History' : 'Riwayat Impor Terakhir';
  String importHistoryStats(int imported, int duplicates, int rejected) =>
      isEnglish
          ? 'Imported: $imported • Duplicates: $duplicates • Rejected: $rejected'
          : 'Impor: $imported • Duplikat: $duplicates • Ditolak: $rejected';
  String get selectWorksheet =>
      isEnglish ? 'Select Worksheet' : 'Pilih Worksheet';
  String rowsCount(int count) => isEnglish ? '$count rows' : '$count baris';
  String sheetRowsInfo(String name, int count) => isEnglish
      ? 'Sheet: $name • $count data rows'
      : 'Lembar: $name • $count baris data';
  String get headerRowLabel =>
      isEnglish ? 'Header Row (Column Titles)' : 'Baris Header (Judul Kolom)';
  String get noHeaderOption => isEnglish
      ? 'No Header (all rows are data)'
      : 'Tanpa Header (semua baris adalah data)';
  String rowPreviewLabel(int rowNumber, String preview) => isEnglish
      ? 'Row $rowNumber${preview.isNotEmpty ? ': $preview' : ' (empty)'}'
      : 'Baris $rowNumber${preview.isNotEmpty ? ': $preview' : ' (kosong)'}';
  String get columnMappingTitle =>
      isEnglish ? 'Column Mapping' : 'Pemetaan Kolom';
  String get columnMappingSub => isEnglish
      ? 'Select columns from your file. Required: Date, Description, and either (Income/Expense) or (Amount).'
      : 'Pilih kolom dari file Anda. Wajib: Tanggal, Deskripsi, serta (Pemasukan/Pengeluaran) atau (Nominal).';
  String get colDate => isEnglish ? 'Date *' : 'Tanggal *';
  String get colDescription =>
      isEnglish ? 'Description *' : 'Deskripsi / Keterangan *';
  String get colCategory =>
      isEnglish ? 'Category (Optional)' : 'Kategori (Opsional)';
  String get colIncome =>
      isEnglish ? 'Income Column (If separate)' : 'Kolom Pemasukan (Jika terpisah)';
  String get colExpense => isEnglish
      ? 'Expense Column (If separate)'
      : 'Kolom Pengeluaran (Jika terpisah)';
  String get colAmount => isEnglish
      ? 'Single Amount Column (Alternative)'
      : 'Kolom Nominal Tunggal (Alternatif)';
  String get colType => isEnglish
      ? 'Transaction Type Column (Optional)'
      : 'Kolom Tipe Transaksi (Opsional)';
  String get colNotes => isEnglish ? 'Notes (Optional)' : 'Catatan (Opsional)';
  String get unmappedOption =>
      isEnglish ? '— Not mapped —' : '— Tidak dipetakan —';
  String columnFallback(int index) =>
      isEnglish ? 'Column $index' : 'Kolom $index';
  String samplePrefix(String header, String sample) =>
      isEnglish ? '$header (e.g. $sample)' : '$header (cth: $sample)';
  String get validateAndPreview =>
      isEnglish ? 'Validate & Preview Data' : 'Validasi & Pratinjau Data';
  String get noValidRowsToImport => isEnglish
      ? 'No new valid rows to import.'
      : 'Tidak ada baris valid baru untuk diimpor.';
  String get confirmImportTitle =>
      isEnglish ? 'Confirm Import' : 'Konfirmasi Impor';
  String confirmImportBody(int validCount, int dupCount, int rejCount) =>
      isEnglish
          ? 'Save $validCount valid transactions to local database?\n\n'
              '• Duplicates skipped: $dupCount\n'
              '• Rejected rows: $rejCount\n\n'
              'Existing data will not be overwritten.'
          : 'Simpan $validCount transaksi valid ke database lokal?\n\n'
              '• Duplikat dilewati: $dupCount\n'
              '• Baris ditolak: $rejCount\n\n'
              'Data lama tidak akan ditimpa.';
  String get importNow => isEnglish ? 'Import Now' : 'Impor Sekarang';
  String importSuccessMsg(int count, String source) => isEnglish
      ? 'Successfully imported $count transactions from "$source".'
      : 'Berhasil mengimpor $count transaksi dari "$source".';
  String get validationSummaryTitle =>
      isEnglish ? 'Validation Summary' : 'Ringkasan Validasi';
  String get validLabel => 'Valid';
  String get duplicateLabel => isEnglish ? 'Duplicates' : 'Duplikat';
  String get rejectedLabel => isEnglish ? 'Rejected' : 'Ditolak';
  String importValidCountBtn(int count) => isEnglish
      ? 'Import $count Valid Transactions'
      : 'Impor $count Transaksi Valid';
  String rejectedRowsCount(int count) =>
      isEnglish ? 'Rejected Rows ($count)' : 'Baris Ditolak ($count)';
  String rejectedRowTitle(int rowNumber, String? reason) => isEnglish
      ? 'Row $rowNumber: ${reason ?? 'Invalid'}'
      : 'Baris $rowNumber: ${reason ?? 'Tidak valid'}';
  String get validPreviewTitle => isEnglish
      ? 'Valid Data Preview (first 20 rows max)'
      : 'Pratinjau Data Valid (maks. 20 baris pertama)';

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
  String signOutPendingWarning(int pending) => isEnglish
      ? '\n\nWarning: there are still $pending transactions not synced to cloud yet. Please tap "Sync Now" first before signing out.'
      : '\n\nPerhatian: masih ada $pending transaksi yang belum tersinkron ke cloud. Sebaiknya tekan "Sinkronkan Sekarang" dulu sebelum keluar.';
  String get signIn => isEnglish ? 'Sign In' : 'Masuk';
  String get offlineSyncError => isEnglish
      ? 'Device is offline. Your data remains safely saved locally.'
      : 'Perangkat sedang offline. Data tetap tersimpan aman di lokal.';

  // Data Sub-page
  String get importSpreadsheet => isEnglish
      ? 'Import Spreadsheet (XLSX / CSV)'
      : 'Impor Spreadsheet (XLSX / CSV)';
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
  String get langIndonesian => isEnglish ? 'Indonesian' : 'Indonesia';
  String get langEnglish => isEnglish ? 'English' : 'Inggris';

  // Information Sub-page
  String get currencyLocale =>
      isEnglish ? 'Currency & Format' : 'Mata Uang & Format';
  String get currencyLocaleSub => isEnglish
      ? 'Indonesian Rupiah (IDR) • Week Monday–Sunday'
      : 'Rupiah Indonesia (IDR) • Pekan Senin–Minggu';
  String get primaryStorage =>
      isEnglish ? 'Primary Storage' : 'Penyimpanan Utama';
  String get appVersionSub => isEnglish
      ? 'Version 1.0.0 • Android Only'
      : 'Versi 1.0.0 • Khusus Android';
}
