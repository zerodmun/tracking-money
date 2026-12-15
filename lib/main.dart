import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'app.dart';
import 'data/database/app_database.dart';
import 'data/datasources/android_file_service.dart';
import 'data/repositories/category_repository.dart';
import 'data/repositories/import_history_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'data/repositories/sync_queue_repository.dart';
import 'data/repositories/transaction_repository.dart';
import 'features/authentication/application/auth_controller.dart';
import 'features/categories/application/category_controller.dart';
import 'features/dashboard/application/dashboard_controller.dart';
import 'features/imports/application/import_controller.dart';
import 'features/reports/application/report_controller.dart';
import 'features/settings/application/settings_controller.dart';
import 'features/synchronization/application/sync_controller.dart';
import 'features/transactions/application/transaction_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Future.wait([
    initializeDateFormatting('id_ID', null),
    initializeDateFormatting('en_US', null),
  ]);

  final database = AppDatabase();
  await database.initialize();

  final fileService = AndroidFileService();
  final txRepository = TransactionRepository(database);
  final catRepository = CategoryRepository(database);
  final settingsRepository = SettingsRepository(database);
  final importHistoryRepository = ImportHistoryRepository(database);
  final syncQueueRepository = SyncQueueRepository(database);

  final settingsController = SettingsController(settingsRepository);
  final authController = AuthController(
    settingsRepository,
    txRepository,
    catRepository,
  );
  final categoryController = CategoryController(catRepository);
  final transactionController = TransactionController(txRepository);
  final dashboardController = DashboardController(txRepository, catRepository);
  final reportController = ReportController(
    txRepository,
    catRepository,
    fileService,
  );
  final importController = ImportController(
    fileService,
    txRepository,
    catRepository,
    importHistoryRepository,
  );
  final syncController = SyncController(
    txRepository: txRepository,
    catRepository: catRepository,
    queueRepository: syncQueueRepository,
    settingsRepository: settingsRepository,
  );

  // Fast local-first bootstrap + auth session restore (offline-safe)
  await Future.wait([
    settingsController.load(),
    authController.initialize(),
    categoryController.loadCategories(),
    transactionController.loadInitial(),
    dashboardController.refresh(),
    reportController.loadReport(),
    syncController.refreshStatus(),
  ]);

  // Auto-sync in background when signed in & online (skeleton follows exact sync duration)
  Future<void> tryAutoSync() async {
    if (!authController.isSignedIn || !settingsController.settings.autoSync) {
      return;
    }
    final uid = authController.uid;
    if (uid == null) return;
    syncController.setRefreshingAfterSync(true);
    try {
      final result = await syncController.syncNow(uid: uid);
      if (result != null &&
          (result.downloadedTransactions > 0 ||
              result.downloadedCategories > 0)) {
        await Future.wait([
          categoryController.loadCategories(),
          transactionController.loadInitial(),
          dashboardController.refresh(),
          reportController.loadReport(),
        ]);
      }
    } finally {
      syncController.setRefreshingAfterSync(false);
    }
  }

  tryAutoSync();
  Connectivity().onConnectivityChanged.listen((results) {
    if (results.any((r) => r != ConnectivityResult.none)) {
      tryAutoSync();
    }
  });

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settingsController),
        ChangeNotifierProvider.value(value: authController),
        ChangeNotifierProvider.value(value: categoryController),
        ChangeNotifierProvider.value(value: transactionController),
        ChangeNotifierProvider.value(value: dashboardController),
        ChangeNotifierProvider.value(value: reportController),
        ChangeNotifierProvider.value(value: importController),
        ChangeNotifierProvider.value(value: syncController),
      ],
      child: const TrackingMoneyApp(),
    ),
  );
}
