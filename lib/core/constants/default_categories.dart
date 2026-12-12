import '../../data/models/category_model.dart';
import '../../data/models/transaction_model.dart';

class DefaultCategories {
  DefaultCategories._();

  static List<CategoryModel> buildInitialCategories(int nowEpochMs) {
    return [
      // Expense categories (sesuai permintaan)
      // Kebutuhan Pokok = Makan, Sabun
      CategoryModel(
        id: 'exp_kebutuhan_pokok',
        name: 'Kebutuhan Pokok',
        type: TransactionType.expense,
        iconKey: 'local_grocery_store',
        colorValue: 0xFF5B5CE6,
        isDefault: true,
        createdAt: nowEpochMs,
        updatedAt: nowEpochMs,
      ),
      // Aset = Peralatan
      CategoryModel(
        id: 'exp_aset',
        name: 'Aset',
        type: TransactionType.expense,
        iconKey: 'build',
        colorValue: 0xFF0EA5E9,
        isDefault: true,
        createdAt: nowEpochMs,
        updatedAt: nowEpochMs,
      ),
      // Perawatan = Servis motor, USG, promil
      CategoryModel(
        id: 'exp_perawatan',
        name: 'Perawatan',
        type: TransactionType.expense,
        iconKey: 'medical_services',
        colorValue: 0xFF10B981,
        isDefault: true,
        createdAt: nowEpochMs,
        updatedAt: nowEpochMs,
      ),
      // Darurat = Nyumbang, tilik wong loro
      CategoryModel(
        id: 'exp_darurat',
        name: 'Darurat',
        type: TransactionType.expense,
        iconKey: 'volunteer_activism',
        colorValue: 0xFFEF4444,
        isDefault: true,
        createdAt: nowEpochMs,
        updatedAt: nowEpochMs,
      ),

      // Income categories
      CategoryModel(
        id: 'inc_pemasukan',
        name: 'Pemasukan',
        type: TransactionType.income,
        iconKey: 'payments',
        colorValue: 0xFF10B981,
        isDefault: true,
        createdAt: nowEpochMs,
        updatedAt: nowEpochMs,
      ),
      CategoryModel(
        id: 'inc_lainnya',
        name: 'Lainnya',
        type: TransactionType.income,
        iconKey: 'account_balance_wallet',
        colorValue: 0xFF5B5CE6,
        isDefault: true,
        createdAt: nowEpochMs,
        updatedAt: nowEpochMs,
      ),
    ];
  }
}
