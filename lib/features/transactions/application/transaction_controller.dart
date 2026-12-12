import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../../../core/constants/app_constants.dart';
import '../../../data/models/transaction_model.dart';
import '../../../data/repositories/transaction_repository.dart';

class TransactionController extends ChangeNotifier {
  final TransactionRepository _repository;
  static const _uuid = Uuid();

  List<TransactionModel> _items = const [];
  TransactionFilter _filter = const TransactionFilter();
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _error;

  TransactionController(this._repository);

  List<TransactionModel> get items => _items;
  TransactionFilter get filter => _filter;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMore => _hasMore;
  String? get error => _error;

  Future<void> loadInitial() async {
    _isLoading = true;
    _error = null;
    _hasMore = true;
    notifyListeners();
    try {
      final page = await _repository.getPaginated(
        filter: _filter,
        limit: AppConstants.defaultPageSize,
        offset: 0,
      );
      _items = page;
      _hasMore = page.length >= AppConstants.defaultPageSize;
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadMore() async {
    if (_isLoading || _isLoadingMore || !_hasMore) return;
    _isLoadingMore = true;
    notifyListeners();
    try {
      final nextPage = await _repository.getPaginated(
        filter: _filter,
        limit: AppConstants.defaultPageSize,
        offset: _items.length,
      );
      _items = [..._items, ...nextPage];
      _hasMore = nextPage.length >= AppConstants.defaultPageSize;
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  Future<void> updateFilter(TransactionFilter newFilter) async {
    _filter = newFilter;
    await loadInitial();
  }

  Future<void> clearFilters() async {
    _filter = const TransactionFilter();
    await loadInitial();
  }

  Future<TransactionModel> addTransaction({
    required String title,
    String? description,
    required int amount,
    required TransactionType type,
    required String categoryId,
    required DateTime date,
    String? paymentMethod,
    String? notes,
    String? userId,
  }) async {
    if (title.trim().isEmpty) {
      throw ArgumentError('Deskripsi transaksi wajib diisi.');
    }
    if (amount <= 0) {
      throw ArgumentError('Nominal harus lebih besar dari 0.');
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    final tx = TransactionModel(
      id: _uuid.v4(),
      userId: userId,
      title: title.trim(),
      description: description?.trim().isEmpty == true
          ? title.trim()
          : (description?.trim() ?? title.trim()),
      amount: amount,
      type: type,
      categoryId: categoryId,
      transactionDate: date.millisecondsSinceEpoch,
      paymentMethod: paymentMethod?.trim().isEmpty == true ? null : paymentMethod,
      notes: notes?.trim().isEmpty == true ? null : notes?.trim(),
      version: 1,
      createdAt: now,
      updatedAt: now,
      syncStatus: userId != null ? SyncStatus.pending : SyncStatus.local,
    );
    await _repository.insert(tx);
    await loadInitial();
    return tx;
  }

  Future<void> editTransaction({
    required TransactionModel existing,
    required String title,
    String? description,
    required int amount,
    required TransactionType type,
    required String categoryId,
    required DateTime date,
    String? paymentMethod,
    String? notes,
  }) async {
    if (title.trim().isEmpty) {
      throw ArgumentError('Deskripsi transaksi wajib diisi.');
    }
    if (amount <= 0) {
      throw ArgumentError('Nominal harus lebih besar dari 0.');
    }
    final updated = existing.copyWith(
      title: title.trim(),
      description: description?.trim().isEmpty == true
          ? title.trim()
          : (description?.trim() ?? title.trim()),
      amount: amount,
      type: type,
      categoryId: categoryId,
      transactionDate: date.millisecondsSinceEpoch,
      paymentMethod: paymentMethod,
      clearPaymentMethod: paymentMethod == null || paymentMethod.trim().isEmpty,
      notes: notes?.trim(),
      clearNotes: notes == null || notes.trim().isEmpty,
    );
    await _repository.update(updated);
    await loadInitial();
  }

  Future<void> deleteTransaction(String id) async {
    await _repository.softDelete(id);
    await loadInitial();
  }
}
