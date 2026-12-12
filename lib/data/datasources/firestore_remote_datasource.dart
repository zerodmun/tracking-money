import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';

abstract class RemoteFinanceDataSource {
  Future<void> upsertTransaction(String uid, TransactionModel tx);
  Future<List<TransactionModel>> fetchTransactions(
    String uid, {
    int? updatedAfterMs,
  });
  Future<void> upsertCategory(String uid, CategoryModel category);
  Future<List<CategoryModel>> fetchCategories(
    String uid, {
    int? updatedAfterMs,
  });
  Future<void> upsertSettings(String uid, Map<String, dynamic> settings);
}

class FirestoreRemoteDataSource implements RemoteFinanceDataSource {
  final FirebaseFirestore _firestore;

  FirestoreRemoteDataSource({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _txCollection(String uid) =>
      _firestore.collection('users').doc(uid).collection('transactions');

  CollectionReference<Map<String, dynamic>> _catCollection(String uid) =>
      _firestore.collection('users').doc(uid).collection('categories');

  DocumentReference<Map<String, dynamic>> _settingsDoc(String uid) =>
      _firestore
          .collection('users')
          .doc(uid)
          .collection('settings')
          .doc('preferences');

  @override
  Future<void> upsertTransaction(String uid, TransactionModel tx) async {
    await _txCollection(uid)
        .doc(tx.id)
        .set(tx.copyWith(userId: uid).toFirestore(), SetOptions(merge: true));
  }

  @override
  Future<List<TransactionModel>> fetchTransactions(
    String uid, {
    int? updatedAfterMs,
  }) async {
    Query<Map<String, dynamic>> query = _txCollection(uid);
    if (updatedAfterMs != null && updatedAfterMs > 0) {
      query = query.where('updatedAt', isGreaterThan: updatedAfterMs);
    }
    final snapshot = await query.get();
    return snapshot.docs
        .map((doc) => TransactionModel.fromFirestore(doc.data()))
        .toList(growable: false);
  }

  @override
  Future<void> upsertCategory(String uid, CategoryModel category) async {
    await _catCollection(uid)
        .doc(category.id)
        .set(category.copyWith(userId: uid).toFirestore(), SetOptions(merge: true));
  }

  @override
  Future<List<CategoryModel>> fetchCategories(
    String uid, {
    int? updatedAfterMs,
  }) async {
    Query<Map<String, dynamic>> query = _catCollection(uid);
    if (updatedAfterMs != null && updatedAfterMs > 0) {
      query = query.where('updatedAt', isGreaterThan: updatedAfterMs);
    }
    final snapshot = await query.get();
    return snapshot.docs
        .map((doc) => CategoryModel.fromFirestore(doc.data()))
        .toList(growable: false);
  }

  @override
  Future<void> upsertSettings(String uid, Map<String, dynamic> settings) async {
    await _settingsDoc(uid).set(settings, SetOptions(merge: true));
  }
}
