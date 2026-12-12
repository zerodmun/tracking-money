import 'transaction_model.dart';

class CategoryModel {
  final String id;
  final String? userId;
  final String name;
  final TransactionType type;
  final String iconKey;
  final int colorValue;
  final bool isDefault;
  final int version;
  final int createdAt;
  final int updatedAt;
  final int? deletedAt;
  final SyncStatus syncStatus;

  const CategoryModel({
    required this.id,
    this.userId,
    required this.name,
    required this.type,
    required this.iconKey,
    required this.colorValue,
    this.isDefault = false,
    this.version = 1,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.syncStatus = SyncStatus.local,
  });

  bool get isDeleted => deletedAt != null;

  CategoryModel copyWith({
    String? id,
    String? userId,
    bool clearUserId = false,
    String? name,
    TransactionType? type,
    String? iconKey,
    int? colorValue,
    bool? isDefault,
    int? version,
    int? createdAt,
    int? updatedAt,
    int? deletedAt,
    bool clearDeletedAt = false,
    SyncStatus? syncStatus,
  }) {
    return CategoryModel(
      id: id ?? this.id,
      userId: clearUserId ? null : (userId ?? this.userId),
      name: name ?? this.name,
      type: type ?? this.type,
      iconKey: iconKey ?? this.iconKey,
      colorValue: colorValue ?? this.colorValue,
      isDefault: isDefault ?? this.isDefault,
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
        'name': name,
        'type': type.value,
        'icon_key': iconKey,
        'color_value': colorValue,
        'is_default': isDefault ? 1 : 0,
        'version': version,
        'created_at': createdAt,
        'updated_at': updatedAt,
        'deleted_at': deletedAt,
        'sync_status': syncStatus.value,
      };

  Map<String, dynamic> toFirestore() => {
        'id': id,
        'userId': userId,
        'name': name,
        'type': type.value,
        'iconKey': iconKey,
        'colorValue': colorValue,
        'isDefault': isDefault,
        'version': version,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
        'deletedAt': deletedAt,
      };

  factory CategoryModel.fromMap(Map<String, Object?> map) {
    return CategoryModel(
      id: map['id'] as String,
      userId: map['user_id'] as String?,
      name: map['name'] as String,
      type: TransactionType.fromString(map['type'] as String),
      iconKey: map['icon_key'] as String,
      colorValue: (map['color_value'] as num).toInt(),
      isDefault: ((map['is_default'] as num?)?.toInt() ?? 0) == 1,
      version: (map['version'] as num?)?.toInt() ?? 1,
      createdAt: (map['created_at'] as num).toInt(),
      updatedAt: (map['updated_at'] as num).toInt(),
      deletedAt: (map['deleted_at'] as num?)?.toInt(),
      syncStatus: SyncStatus.fromString((map['sync_status'] as String?) ?? 'local'),
    );
  }

  factory CategoryModel.fromFirestore(Map<String, dynamic> map) {
    return CategoryModel(
      id: map['id'] as String,
      userId: map['userId'] as String?,
      name: map['name'] as String,
      type: TransactionType.fromString(map['type'] as String),
      iconKey: map['iconKey'] as String,
      colorValue: (map['colorValue'] as num).toInt(),
      isDefault: map['isDefault'] as bool? ?? false,
      version: (map['version'] as num?)?.toInt() ?? 1,
      createdAt: (map['createdAt'] as num).toInt(),
      updatedAt: (map['updatedAt'] as num).toInt(),
      deletedAt: (map['deletedAt'] as num?)?.toInt(),
      syncStatus: SyncStatus.synced,
    );
  }
}
