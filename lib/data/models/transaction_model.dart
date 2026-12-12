enum TransactionType {
  income,
  expense;

  String get value => name;

  static TransactionType fromString(String raw) {
    return raw.toLowerCase() == 'income'
        ? TransactionType.income
        : TransactionType.expense;
  }
}

enum SyncStatus {
  local,
  pending,
  synced,
  failed;

  String get value => name;

  static SyncStatus fromString(String raw) {
    return SyncStatus.values.firstWhere(
      (e) => e.name == raw.toLowerCase(),
      orElse: () => SyncStatus.local,
    );
  }
}

class TransactionModel {
  final String id;
  final String? userId;
  final String title;
  final String? description;
  final int amount;
  final TransactionType type;
  final String categoryId;
  final int transactionDate;
  final String? paymentMethod;
  final String? notes;
  final String? importFingerprint;
  final int version;
  final int createdAt;
  final int updatedAt;
  final int? deletedAt;
  final SyncStatus syncStatus;

  const TransactionModel({
    required this.id,
    this.userId,
    required this.title,
    this.description,
    required this.amount,
    required this.type,
    required this.categoryId,
    required this.transactionDate,
    this.paymentMethod,
    this.notes,
    this.importFingerprint,
    this.version = 1,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.syncStatus = SyncStatus.local,
  });

  DateTime get date => DateTime.fromMillisecondsSinceEpoch(transactionDate);
  bool get isDeleted => deletedAt != null;
  bool get isIncome => type == TransactionType.income;
  bool get isExpense => type == TransactionType.expense;

  TransactionModel copyWith({
    String? id,
    String? userId,
    bool clearUserId = false,
    String? title,
    String? description,
    bool clearDescription = false,
    int? amount,
    TransactionType? type,
    String? categoryId,
    int? transactionDate,
    String? paymentMethod,
    bool clearPaymentMethod = false,
    String? notes,
    bool clearNotes = false,
    String? importFingerprint,
    int? version,
    int? createdAt,
    int? updatedAt,
    int? deletedAt,
    bool clearDeletedAt = false,
    SyncStatus? syncStatus,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      userId: clearUserId ? null : (userId ?? this.userId),
      title: title ?? this.title,
      description:
          clearDescription ? null : (description ?? this.description),
      amount: amount ?? this.amount,
      type: type ?? this.type,
      categoryId: categoryId ?? this.categoryId,
      transactionDate: transactionDate ?? this.transactionDate,
      paymentMethod:
          clearPaymentMethod ? null : (paymentMethod ?? this.paymentMethod),
      notes: clearNotes ? null : (notes ?? this.notes),
      importFingerprint: importFingerprint ?? this.importFingerprint,
      version: version ?? this.version,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'user_id': userId,
        'title': title,
        'description': description,
        'amount': amount,
        'type': type.value,
        'category_id': categoryId,
        'transaction_date': transactionDate,
        'payment_method': paymentMethod,
        'notes': notes,
        'import_fingerprint': importFingerprint,
        'version': version,
        'created_at': createdAt,
        'updated_at': updatedAt,
        'deleted_at': deletedAt,
        'sync_status': syncStatus.value,
      };

  Map<String, dynamic> toFirestore() => {
        'id': id,
        'userId': userId,
        'title': title,
        'description': description,
        'amount': amount,
        'type': type.value,
        'categoryId': categoryId,
        'transactionDate': transactionDate,
        'paymentMethod': paymentMethod,
        'notes': notes,
        'importFingerprint': importFingerprint,
        'version': version,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
        'deletedAt': deletedAt,
      };

  factory TransactionModel.fromMap(Map<String, Object?> map) {
    return TransactionModel(
      id: map['id'] as String,
      userId: map['user_id'] as String?,
      title: map['title'] as String,
      description: map['description'] as String?,
      amount: (map['amount'] as num).toInt(),
      type: TransactionType.fromString(map['type'] as String),
      categoryId: map['category_id'] as String,
      transactionDate: (map['transaction_date'] as num).toInt(),
      paymentMethod: map['payment_method'] as String?,
      notes: map['notes'] as String?,
      importFingerprint: map['import_fingerprint'] as String?,
      version: (map['version'] as num?)?.toInt() ?? 1,
      createdAt: (map['created_at'] as num).toInt(),
      updatedAt: (map['updated_at'] as num).toInt(),
      deletedAt: (map['deleted_at'] as num?)?.toInt(),
      syncStatus: SyncStatus.fromString((map['sync_status'] as String?) ?? 'local'),
    );
  }

  factory TransactionModel.fromFirestore(Map<String, dynamic> map) {
    return TransactionModel(
      id: map['id'] as String,
      userId: map['userId'] as String?,
      title: map['title'] as String,
      description: map['description'] as String?,
      amount: (map['amount'] as num).toInt(),
      type: TransactionType.fromString(map['type'] as String),
      categoryId: map['categoryId'] as String,
      transactionDate: (map['transactionDate'] as num).toInt(),
      paymentMethod: map['paymentMethod'] as String?,
      notes: map['notes'] as String?,
      importFingerprint: map['importFingerprint'] as String?,
      version: (map['version'] as num?)?.toInt() ?? 1,
      createdAt: (map['createdAt'] as num).toInt(),
      updatedAt: (map['updatedAt'] as num).toInt(),
      deletedAt: (map['deletedAt'] as num?)?.toInt(),
      syncStatus: SyncStatus.synced,
    );
  }
}
