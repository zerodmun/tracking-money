import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import '../../../data/datasources/firestore_remote_datasource.dart';
import '../../../data/models/transaction_model.dart';
import '../../../data/repositories/category_repository.dart';
import '../../../data/repositories/settings_repository.dart';
import '../../../data/repositories/sync_queue_repository.dart';
import '../../../data/repositories/transaction_repository.dart';
import '../../../domain/usecases/sync_conflict_resolver.dart';

class SyncResult {
  final int uploadedCategories;
  final int uploadedTransactions;
  final int downloadedCategories;
  final int downloadedTransactions;
  final int failedCount;

  const SyncResult({
    required this.uploadedCategories,
    required this.uploadedTransactions,
    required this.downloadedCategories,
    required this.downloadedTransactions,
    required this.failedCount,
  });
}

class SyncController extends ChangeNotifier {
  final TransactionRepository txRepository;
  final CategoryRepository catRepository;
  final SyncQueueRepository queueRepository;
  final SettingsRepository settingsRepository;
  final RemoteFinanceDataSource? _remoteOverride;

  bool _isSyncing = false;
  bool _isRefreshingAfterSync = false;
  int _pendingCount = 0;
  int? _lastSyncAt;
  String? _lastError;
  SyncResult? _lastResult;

  SyncController({
    required this.txRepository,
    required this.catRepository,
    required this.queueRepository,
    required this.settingsRepository,
    RemoteFinanceDataSource? remoteDataSource,
  }) : _remoteOverride = remoteDataSource;

  bool get isSyncing => _isSyncing;
  bool get showSyncSkeleton => _isSyncing || _isRefreshingAfterSync;
  int get pendingCount => _pendingCount;
  int? get lastSyncAt => _lastSyncAt;
  String? get lastError => _lastError;
  SyncResult? get lastResult => _lastResult;

  void setRefreshingAfterSync(bool value) {
    if (_isRefreshingAfterSync == value) return;
    _isRefreshingAfterSync = value;
    notifyListeners();
  }

  Future<void> refreshStatus() async {
    _pendingCount = await txRepository.countPendingSync();
    final settings = await settingsRepository.load();
    _lastSyncAt = settings.lastSyncAt;
    notifyListeners();
  }

  Future<bool> hasNetworkConnection() async {
    try {
      final connectivity = await Connectivity().checkConnectivity();
      return connectivity.any((r) => r != ConnectivityResult.none);
    } catch (_) {
      return true;
    }
  }

  Future<SyncResult?> syncNow({
    required String uid,
    bool checkConnectivity = true,
  }) async {
    if (_isSyncing) return null;
    if (checkConnectivity && !await hasNetworkConnection()) {
      _lastError = 'Perangkat sedang offline. Data tetap tersimpan aman di lokal.';
      notifyListeners();
      return null;
    }

    _isSyncing = true;
    _lastError = null;
    notifyListeners();

    final remote = _remoteOverride ?? FirestoreRemoteDataSource();
    int upCat = 0;
    int upTx = 0;
    int downCat = 0;
    int downTx = 0;
    int failed = 0;

    try {
      // 1. Push pending categories first (transactions reference categories)
      final pendingCats = await catRepository.getPendingForSync();
      for (final cat in pendingCats) {
        try {
          await remote.upsertCategory(uid, cat);
          await catRepository.markSyncStatus(cat.id, SyncStatus.synced);
          await queueRepository.remove('category', cat.id);
          upCat++;
        } catch (e) {
          await catRepository.markSyncStatus(cat.id, SyncStatus.failed);
          await queueRepository.markFailure('category', cat.id, e.toString());
          failed++;
        }
      }

      // 2. Push pending transactions (including soft-delete tombstones)
      final pendingTxs = await txRepository.getPendingForSync();
      for (final tx in pendingTxs) {
        try {
          await remote.upsertTransaction(uid, tx);
          await txRepository.markSyncStatus(tx.id, SyncStatus.synced);
          await queueRepository.remove('transaction', tx.id);
          upTx++;
        } catch (e) {
          await txRepository.markSyncStatus(tx.id, SyncStatus.failed);
          await queueRepository.markFailure('transaction', tx.id, e.toString());
          failed++;
        }
      }

      // 3. Pull remote categories & resolve conflicts explicitly
      final remoteCats = await remote.fetchCategories(uid);
      for (final remoteCat in remoteCats) {
        final localCat =
            await catRepository.getById(remoteCat.id, includeDeleted: true);
        if (localCat == null) {
          await catRepository.upsertFromRemote(remoteCat);
          downCat++;
        } else {
          final winner = SyncConflictResolver.resolveCategory(
            local: localCat,
            remote: remoteCat,
          );
          if (winner == ConflictWinner.remote) {
            await catRepository.upsertFromRemote(remoteCat);
            downCat++;
          } else if (winner == ConflictWinner.local) {
            await remote.upsertCategory(uid, localCat);
            await catRepository.markSyncStatus(localCat.id, SyncStatus.synced);
            upCat++;
          }
        }
      }

      // 4. Pull remote transactions & resolve conflicts explicitly (batch write to SQLite)
      final remoteTxs = await remote.fetchTransactions(uid);
      final toUpsertLocally = <TransactionModel>[];
      for (final remoteTx in remoteTxs) {
        final localTx =
            await txRepository.getById(remoteTx.id, includeDeleted: true);
        if (localTx == null) {
          toUpsertLocally.add(remoteTx);
          downTx++;
        } else {
          final winner = SyncConflictResolver.resolveTransaction(
            local: localTx,
            remote: remoteTx,
          );
          if (winner == ConflictWinner.remote) {
            toUpsertLocally.add(remoteTx);
            downTx++;
          } else if (winner == ConflictWinner.local) {
            await remote.upsertTransaction(uid, localTx);
            await txRepository.markSyncStatus(localTx.id, SyncStatus.synced);
            upTx++;
          }
        }
      }
      if (toUpsertLocally.isNotEmpty) {
        await txRepository.upsertBatchFromRemote(toUpsertLocally);
      }

      final now = DateTime.now().millisecondsSinceEpoch;
      await settingsRepository.updateUserLastSync(uid, now);
      _lastSyncAt = now;

      _lastResult = SyncResult(
        uploadedCategories: upCat,
        uploadedTransactions: upTx,
        downloadedCategories: downCat,
        downloadedTransactions: downTx,
        failedCount: failed,
      );
      _pendingCount = await txRepository.countPendingSync();
      return _lastResult;
    } catch (e) {
      _lastError = e.toString();
      return null;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }
}
