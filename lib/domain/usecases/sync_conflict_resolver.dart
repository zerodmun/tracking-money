import '../../data/models/category_model.dart';
import '../../data/models/transaction_model.dart';

enum ConflictWinner {
  local,
  remote,
  identical,
}

class SyncConflictResolver {
  SyncConflictResolver._();

  /// Resolves conflict between a local and remote transaction using:
  /// 1. Identical version + updatedAt + deletedAt -> no-op (prevents sync loops).
  /// 2. Higher [version] wins.
  /// 3. If versions tie, newer [updatedAt] wins.
  /// 4. If both tie and one side is a soft-delete tombstone, tombstone wins
  ///    so deleted records never resurrect.
  static ConflictWinner resolveTransaction({
    required TransactionModel local,
    required TransactionModel remote,
  }) {
    if (local.version == remote.version &&
        local.updatedAt == remote.updatedAt &&
        local.deletedAt == remote.deletedAt) {
      return ConflictWinner.identical;
    }

    if (local.version != remote.version) {
      return local.version > remote.version
          ? ConflictWinner.local
          : ConflictWinner.remote;
    }

    if (local.updatedAt != remote.updatedAt) {
      return local.updatedAt > remote.updatedAt
          ? ConflictWinner.local
          : ConflictWinner.remote;
    }

    if (local.isDeleted != remote.isDeleted) {
      return local.isDeleted ? ConflictWinner.local : ConflictWinner.remote;
    }

    return ConflictWinner.remote;
  }

  static ConflictWinner resolveCategory({
    required CategoryModel local,
    required CategoryModel remote,
  }) {
    if (local.version == remote.version &&
        local.updatedAt == remote.updatedAt &&
        local.deletedAt == remote.deletedAt) {
      return ConflictWinner.identical;
    }

    if (local.version != remote.version) {
      return local.version > remote.version
          ? ConflictWinner.local
          : ConflictWinner.remote;
    }

    if (local.updatedAt != remote.updatedAt) {
      return local.updatedAt > remote.updatedAt
          ? ConflictWinner.local
          : ConflictWinner.remote;
    }

    if (local.isDeleted != remote.isDeleted) {
      return local.isDeleted ? ConflictWinner.local : ConflictWinner.remote;
    }

    return ConflictWinner.remote;
  }
}
