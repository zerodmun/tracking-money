import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../../../data/models/category_model.dart';
import '../../../data/models/transaction_model.dart';
import '../../../data/repositories/category_repository.dart';

class CategoryController extends ChangeNotifier {
  final CategoryRepository _repository;
  static const _uuid = Uuid();

  List<CategoryModel> _categories = const [];
  bool _isLoading = false;
  String? _error;

  CategoryController(this._repository);

  List<CategoryModel> get categories => _categories;
  List<CategoryModel> get expenseCategories => _categories
      .where((c) => c.type == TransactionType.expense)
      .toList(growable: false);
  List<CategoryModel> get incomeCategories => _categories
      .where((c) => c.type == TransactionType.income)
      .toList(growable: false);
  Map<String, CategoryModel> get byId => {
        for (final c in _categories) c.id: c,
      };
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadCategories() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _categories = await _repository.getAll();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> saveCategory({
    CategoryModel? existing,
    required String name,
    required TransactionType type,
    required String iconKey,
    required int colorValue,
    String? userId,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Nama kategori tidak boleh kosong.');
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    final model = existing != null
        ? existing.copyWith(
            name: trimmed,
            type: type,
            iconKey: iconKey,
            colorValue: colorValue,
            version: existing.version + 1,
            updatedAt: now,
            syncStatus: (existing.userId != null ||
                    existing.syncStatus == SyncStatus.synced)
                ? SyncStatus.pending
                : SyncStatus.local,
          )
        : CategoryModel(
            id: _uuid.v4(),
            userId: userId,
            name: trimmed,
            type: type,
            iconKey: iconKey,
            colorValue: colorValue,
            isDefault: false,
            version: 1,
            createdAt: now,
            updatedAt: now,
            syncStatus: userId != null ? SyncStatus.pending : SyncStatus.local,
          );
    await _repository.upsert(model);
    await loadCategories();
  }

  Future<int> countTransactionsUsing(String categoryId) {
    return _repository.countActiveTransactions(categoryId);
  }

  Future<void> deleteCategory(
    String categoryId, {
    String? reassignToCategoryId,
  }) async {
    await _repository.deleteCategory(
      categoryId,
      reassignToCategoryId: reassignToCategoryId,
    );
    await loadCategories();
  }
}
