import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:tracking_money/data/database/app_database.dart';
import 'package:tracking_money/data/datasources/firestore_remote_datasource.dart';
import 'package:tracking_money/data/models/category_model.dart';
import 'package:tracking_money/data/models/transaction_model.dart';
import 'package:tracking_money/data/repositories/category_repository.dart';
import 'package:tracking_money/data/repositories/settings_repository.dart';
import 'package:tracking_money/data/repositories/sync_queue_repository.dart';
import 'package:tracking_money/data/repositories/transaction_repository.dart';
import 'package:tracking_money/domain/usecases/sync_conflict_resolver.dart';
import 'package:tracking_money/features/synchronization/application/sync_controller.dart';
import '../helpers/ffi_sqlite_driver.dart';

class _FakeRemoteDataSource implements RemoteFinanceDataSource {
  final Map<String, TransactionModel> remoteTxs = {};
  final Map<String, CategoryModel> remoteCats = {};

  @override
  Future<List<CategoryModel>> fetchCategories(String uid, {int? updatedAfterMs}) async {
    return remoteCats.values.toList();
  }

  @override
  Future<List<TransactionModel>> fetchTransactions(String uid, {int? updatedAfterMs}) async {
    return remoteTxs.values.toList();
  }

  @override
  Future<void> upsertCategory(String uid, CategoryModel category) async {
    remoteCats[category.id] = category.copyWith(userId: uid);
  }

  @override
  Future<void> upsertSettings(String uid, Map<String, dynamic> settings) async {}

  @override
  Future<void> upsertTransaction(String uid, TransactionModel tx) async {
    remoteTxs[tx.id] = tx.copyWith(userId: uid);
  }
}

void main() {
  group('SyncConflictResolver', () {
    final baseTx = TransactionModel(
      id: 'tx-1',
      title: 'Kopi',
      amount: 25000,
      type: TransactionType.expense,
      categoryId: 'exp_food',
      transactionDate: 1000,
      version: 2,
      createdAt: 1000,
      updatedAt: 2000,
    );

    test('returns identical when version, updatedAt, and deletedAt match', () {
      expect(
        SyncConflictResolver.resolveTransaction(local: baseTx, remote: baseTx),
        ConflictWinner.identical,
      );
    });

    test('higher version wins regardless of timestamp drift', () {
      final localNewerVersion = baseTx.copyWith(version: 3, updatedAt: 1500);
      expect(
        SyncConflictResolver.resolveTransaction(
          local: localNewerVersion,
          remote: baseTx,
        ),
        ConflictWinner.local,
      );
    });

    test('soft-delete tombstone wins on version + updatedAt tie to prevent resurrection', () {
      final localDeleted = baseTx.copyWith(deletedAt: 2000);
      expect(
        SyncConflictResolver.resolveTransaction(
          local: localDeleted,
          remote: baseTx,
        ),
        ConflictWinner.local,
      );
    });
  });

  group('Real SQLite Persistence, Category Reassignment & Reconnect Sync', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('tracking_money_test_');
    });

    tearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });

    test('persists offline transactions across DB restart and syncs cleanly on reconnect', () async {
      final driver1 = FfiSqliteDriver(baseDir: tempDir.path);
      final db1 = AppDatabase(driver: driver1, dbName: 'app.db');
      await db1.initialize();

      final txRepo1 = TransactionRepository(db1);
      final catRepo1 = CategoryRepository(db1);

      // Default categories seeded (4 expense + 2 income)
      final cats = await catRepo1.getAll();
      expect(cats.length, 6);

      // Offline insert
      final now = DateTime(2026, 12, 11).millisecondsSinceEpoch;
      await txRepo1.insert(TransactionModel(
        id: 'offline-1',
        title: 'Sarapan Bubur',
        amount: 18000,
        type: TransactionType.expense,
        categoryId: 'exp_kebutuhan_pokok',
        transactionDate: now,
        createdAt: now,
        updatedAt: now,
      ));
      await db1.close();

      // Simulate app restart (reopen same SQLite file)
      final driver2 = FfiSqliteDriver(baseDir: tempDir.path);
      final db2 = AppDatabase(driver: driver2, dbName: 'app.db');
      await db2.initialize();

      final txRepo2 = TransactionRepository(db2);
      final catRepo2 = CategoryRepository(db2);
      final queueRepo2 = SyncQueueRepository(db2);
      final settingsRepo2 = SettingsRepository(db2);

      final persisted = await txRepo2.getById('offline-1');
      expect(persisted, isNotNull);
      expect(persisted!.amount, 18000);

      // Link local records to user account & sync with remote
      await catRepo2.assignUserIdToLocalRecords('uid-123');
      await txRepo2.assignUserIdToLocalRecords('uid-123');

      final fakeRemote = _FakeRemoteDataSource();
      fakeRemote.remoteTxs['remote-1'] = TransactionModel(
        id: 'remote-1',
        userId: 'uid-123',
        title: 'Freelance Design',
        amount: 1500000,
        type: TransactionType.income,
        categoryId: 'inc_pemasukan',
        transactionDate: now,
        version: 1,
        createdAt: now,
        updatedAt: now,
      );

      final syncCtrl = SyncController(
        txRepository: txRepo2,
        catRepository: catRepo2,
        queueRepository: queueRepo2,
        settingsRepository: settingsRepo2,
        remoteDataSource: fakeRemote,
      );

      final result = await syncCtrl.syncNow(
        uid: 'uid-123',
        checkConnectivity: false,
      );
      expect(result, isNotNull);
      expect(result!.uploadedTransactions, 1);
      expect(result.downloadedTransactions, 1);
      expect(fakeRemote.remoteTxs.containsKey('offline-1'), isTrue);

      final totals = await txRepo2.getTotals();
      expect(totals.totalIncome, 1500000);
      expect(totals.totalExpense, 18000);
      expect(totals.balance, 1482000);

      // Test safe category deletion with reassignment
      await catRepo2.deleteCategory('exp_kebutuhan_pokok', reassignToCategoryId: 'exp_darurat');
      final movedTx = await txRepo2.getById('offline-1');
      expect(movedTx!.categoryId, 'exp_darurat');

      // Test account isolation: clearing account-scoped data removes Account A's
      // transactions and restores the 6 clean default categories for Account B
      await db2.clearAccountScopedData();
      final afterClearTxs = await txRepo2.getAllActive();
      final afterClearCats = await catRepo2.getAll();
      final afterClearTotals = await txRepo2.getTotals();
      expect(afterClearTxs, isEmpty);
      expect(afterClearCats.length, 6);
      expect(afterClearTotals.balance, 0);

      await db2.close();
    });
  });
}
