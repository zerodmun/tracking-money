import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:tracking_money/app.dart';
import 'package:tracking_money/data/database/app_database.dart';
import 'package:tracking_money/data/datasources/android_file_service.dart';
import 'package:tracking_money/data/repositories/category_repository.dart';
import 'package:tracking_money/data/repositories/import_history_repository.dart';
import 'package:tracking_money/data/repositories/settings_repository.dart';
import 'package:tracking_money/data/repositories/sync_queue_repository.dart';
import 'package:tracking_money/data/repositories/transaction_repository.dart';
import 'package:tracking_money/features/authentication/application/auth_controller.dart';
import 'package:tracking_money/features/categories/application/category_controller.dart';
import 'package:tracking_money/features/dashboard/application/dashboard_controller.dart';
import 'package:tracking_money/features/imports/application/import_controller.dart';
import 'package:tracking_money/features/imports/presentation/import_wizard_page.dart';
import 'package:tracking_money/features/reports/application/report_controller.dart';
import 'package:tracking_money/features/settings/application/settings_controller.dart';
import 'package:tracking_money/features/synchronization/application/sync_controller.dart';
import 'package:tracking_money/features/transactions/application/transaction_controller.dart';
import 'package:tracking_money/features/transactions/presentation/transaction_form_page.dart';
import 'package:tracking_money/shared/widgets/skeleton_widgets.dart';
import '../helpers/ffi_sqlite_driver.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await initializeDateFormatting('id_ID', null);
    await initializeDateFormatting('en_US', null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.trackingmoney.app/theme'),
      (call) async => null,
    );
  });

  Future<({
    Widget app,
    AppDatabase db,
    ImportController importCtrl,
    AuthController authCtrl,
    SettingsController settingsCtrl,
    SyncController syncCtrl,
    DashboardController dashCtrl,
  })>
      buildTestHarness({bool signedIn = true}) async {
    final driver = FfiSqliteDriver();
    final db = AppDatabase(driver: driver, dbName: ':memory:');
    await db.initialize();

    final fileService = AndroidFileService();
    final txRepo = TransactionRepository(db);
    final catRepo = CategoryRepository(db);
    final settingsRepo = SettingsRepository(db);
    final historyRepo = ImportHistoryRepository(db);
    final queueRepo = SyncQueueRepository(db);

    final settingsCtrl = SettingsController(settingsRepo);
    final authCtrl = AuthController(settingsRepo, txRepo, catRepo);
    final catCtrl = CategoryController(catRepo);
    final txCtrl = TransactionController(txRepo);
    final dashCtrl = DashboardController(txRepo, catRepo);
    final reportCtrl = ReportController(txRepo, catRepo, fileService);
    final importCtrl = ImportController(
      fileService,
      txRepo,
      catRepo,
      historyRepo,
    );
    final syncCtrl = SyncController(
      txRepository: txRepo,
      catRepository: catRepo,
      queueRepository: queueRepo,
      settingsRepository: settingsRepo,
    );

    if (signedIn) {
      await authCtrl.setLocalSessionForTest(
        uid: 'test-user-1',
        email: 'user@example.com',
      );
    }

    await Future.wait([
      settingsCtrl.load(),
      catCtrl.loadCategories(),
      txCtrl.loadInitial(),
      dashCtrl.refresh(),
      reportCtrl.loadReport(),
      syncCtrl.refreshStatus(),
    ]);

    final app = MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settingsCtrl),
        ChangeNotifierProvider.value(value: authCtrl),
        ChangeNotifierProvider.value(value: catCtrl),
        ChangeNotifierProvider.value(value: txCtrl),
        ChangeNotifierProvider.value(value: dashCtrl),
        ChangeNotifierProvider.value(value: reportCtrl),
        ChangeNotifierProvider.value(value: importCtrl),
        ChangeNotifierProvider.value(value: syncCtrl),
      ],
      child: const TrackingMoneyApp(),
    );

    return (
      app: app,
      db: db,
      importCtrl: importCtrl,
      authCtrl: authCtrl,
      settingsCtrl: settingsCtrl,
      syncCtrl: syncCtrl,
      dashCtrl: dashCtrl,
    );
  }

  testWidgets('Auth Gate blocks unauthenticated users until signed in',
      (tester) async {
    final harness = await buildTestHarness(signedIn: false);
    addTearDown(() => harness.db.close());

    await tester.pumpWidget(harness.app);
    await tester.pumpAndSettle();

    expect(find.text('Masuk Sekarang'), findsOneWidget);
    expect(find.text('Total Saldo'), findsNothing);

    // Switch to Daftar mode
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();
    expect(find.text('Daftar & Mulai'), findsOneWidget);
  });

  testWidgets('Dashboard, Transaction Form validation & creation, History, and Report filters',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final harness = await buildTestHarness();
    addTearDown(() => harness.db.close());

    await tester.pumpWidget(harness.app);
    await tester.pumpAndSettle();

    // 1. Dashboard renders capitalized greeting, balance card & bottom bar destinations
    expect(find.text('Selamat Datang,'), findsOneWidget);
    expect(find.text('User'), findsOneWidget);
    expect(find.text('Total Saldo'), findsOneWidget);
    expect(find.text('IDR'), findsNothing);
    expect(find.byIcon(Icons.filter_list_rounded), findsOneWidget);
    expect(find.text('Aksi Cepat'), findsNothing);
    expect(find.text('Transaksi Terbaru'), findsNothing);
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Transaksi'), findsOneWidget);
    expect(find.text('Laporan'), findsOneWidget);
    expect(find.text('Pengaturan'), findsOneWidget);

    // 2. Open Transaction Form via centered '+' button
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(TransactionFormPage), findsOneWidget);

    // Submit empty form -> validation errors appear
    final formList = find.descendant(
      of: find.byType(TransactionFormPage),
      matching: find.byType(ListView),
    );
    await tester.drag(formList, const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan Transaksi'));
    await tester.pumpAndSettle();

    // Scroll back up to verify validation error messages
    await tester.drag(formList, const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(find.text('Nominal wajib diisi'), findsOneWidget);
    expect(find.text('Deskripsi transaksi wajib diisi'), findsOneWidget);

    // Fill valid expense transaction and save
    await tester.enterText(find.byType(TextFormField).at(0), '75000');
    await tester.enterText(find.byType(TextFormField).at(1), 'Makan Malam');
    await tester.drag(formList, const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan Transaksi'));
    await tester.pumpAndSettle();

    // Verify back on Dashboard with updated balance
    expect(find.text('-Rp 75.000'), findsWidgets);

    // 3. Navigate to Transactions tab & verify record appears
    await tester.tap(find.text('Transaksi'));
    await tester.pumpAndSettle();
    expect(find.text('Makan Malam'), findsWidgets);

    // 4. Navigate to Reports tab (in bottom navigation bar) & switch period filters
    await tester.tap(find.text('Laporan').last);
    await tester.pumpAndSettle();
    expect(find.text('Laporan Keuangan'), findsOneWidget);
    await tester.tap(find.text('Mingguan'));
    await tester.pumpAndSettle();
    expect(find.text('Perbandingan Harian (Senin - Minggu)'), findsOneWidget);

    await tester.tap(find.text('Tahunan'));
    await tester.pumpAndSettle();
    expect(find.text('Perbandingan Bulanan (Jan - Des)'), findsOneWidget);
  });

  testWidgets('Import Wizard previews valid & rejected rows accurately',
      (tester) async {
    final harness = await buildTestHarness();
    addTearDown(() => harness.db.close());

    const csv = '''Tanggal,Keterangan,Kategori,Pengeluaran
10/12/2026,Kopi Susu,Food & Beverage,28000
,Baris Rusak,Food & Beverage,10000
''';
    harness.importCtrl.loadFromBytes(
      fileName: 'sample.csv',
      bytes: Uint8List.fromList(utf8.encode(csv)),
    );

    await tester.pumpWidget(harness.app);
    await tester.pumpAndSettle();

    // Open Import Wizard via Pengaturan -> Data -> Impor Spreadsheet
    await tester.tap(find.text('Pengaturan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Data'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Impor Spreadsheet (XLSX / CSV)'));
    await tester.pumpAndSettle();
    expect(find.byType(ImportWizardPage), findsOneWidget);

    // Trigger validation & preview
    await tester.ensureVisible(find.text('Validasi & Pratinjau Data'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Validasi & Pratinjau Data'));
    await tester.pumpAndSettle();

    expect(find.text('Ringkasan Validasi'), findsOneWidget);
    expect(find.text('Impor 1 Transaksi Valid'), findsOneWidget);
    expect(find.text('Baris Ditolak (1)'), findsOneWidget);
  });

  testWidgets('Sync skeleton follows cloud sync state and Balance filter has 2 options',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final harness = await buildTestHarness();
    addTearDown(() => harness.db.close());

    await tester.pumpWidget(harness.app);
    await tester.pumpAndSettle();

    // Simulate active cloud sync -> skeleton shown, no old loading banner
    harness.syncCtrl.setRefreshingAfterSync(true);
    await tester.pump();
    expect(find.byType(DashboardSkeleton), findsOneWidget);
    expect(find.text('Menyinkronkan data dari cloud...'), findsNothing);
    expect(find.text('Total Saldo'), findsNothing);

    // Sync finishes -> skeleton immediately replaced by data
    harness.syncCtrl.setRefreshingAfterSync(false);
    await tester.pumpAndSettle();
    expect(find.byType(DashboardSkeleton), findsNothing);
    expect(find.text('Total Saldo'), findsOneWidget);

    // Tap filter icon on Balance card -> shows exactly 2 options (Per Bulan & Per Tahun)
    await tester.tap(find.byIcon(Icons.filter_list_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Per Bulan'), findsOneWidget);
    expect(find.text('Per Tahun'), findsOneWidget);

    await tester.tap(find.text('Per Tahun'));
    await tester.pumpAndSettle();
    expect(harness.dashCtrl.balanceFilter, BalanceFilterPeriod.yearly);
  });

  testWidgets('Switching language between English and Indonesian updates UI consistently',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final harness = await buildTestHarness();
    addTearDown(() => harness.db.close());

    await tester.pumpWidget(harness.app);
    await tester.pumpAndSettle();

    // Switch to English
    await harness.settingsCtrl.setLanguage('en');
    await tester.pumpAndSettle();

    expect(find.text('Welcome,'), findsOneWidget);
    expect(find.text('Total Balance'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Transactions'), findsOneWidget);
    expect(find.text('Reports'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Total Saldo'), findsNothing);
    expect(find.text('Beranda'), findsNothing);

    // Check balance filter options in English
    await tester.tap(find.byIcon(Icons.filter_list_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Monthly'), findsOneWidget);
    expect(find.text('Yearly'), findsOneWidget);
    await tester.tap(find.text('Monthly'));
    await tester.pumpAndSettle();

    // Check Settings tab in English
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('Account'), findsOneWidget);
    expect(find.text('Appearance'), findsOneWidget);

    // Switch back to Indonesian
    await harness.settingsCtrl.setLanguage('id');
    await tester.pumpAndSettle();
    expect(find.text('Tertunda'), findsOneWidget);
    expect(find.text('Akun'), findsOneWidget);
    expect(find.text('Tampilan'), findsOneWidget);
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Home'), findsNothing);
  });
}
