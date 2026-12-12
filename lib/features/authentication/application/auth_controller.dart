import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../../../data/repositories/category_repository.dart';
import '../../../data/repositories/settings_repository.dart';
import '../../../data/repositories/transaction_repository.dart';

class AuthController extends ChangeNotifier {
  final SettingsRepository _settingsRepository;
  final TransactionRepository _txRepository;
  final CategoryRepository _catRepository;

  bool _firebaseAvailable = false;
  bool _initialized = false;
  User? _currentUser;
  String? _cachedUid;
  String? _cachedEmail;
  bool _isBusy = false;
  String? _error;
  StreamSubscription<User?>? _authSub;

  AuthController(
    this._settingsRepository,
    this._txRepository,
    this._catRepository,
  );

  bool get firebaseAvailable => _firebaseAvailable;
  bool get initialized => _initialized;
  User? get currentUser => _currentUser;
  String? get uid => _currentUser?.uid ?? _cachedUid;
  String? get email => _currentUser?.email ?? _cachedEmail;
  bool get isSignedIn => uid != null && uid!.isNotEmpty;
  bool get isBusy => _isBusy;
  String? get error => _error;

  Future<void> initialize() async {
    // 1. Load locally persisted session first so offline launch is instant
    _cachedUid = await _settingsRepository.getSetting('active_uid');
    _cachedEmail = await _settingsRepository.getSetting('active_email');

    // 2. Initialize Firebase Auth if configured
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _firebaseAvailable = Firebase.apps.isNotEmpty;
      if (_firebaseAvailable) {
        _currentUser = FirebaseAuth.instance.currentUser;
        if (_currentUser != null) {
          await _persistSession(
            _currentUser!.uid,
            _currentUser!.email ?? _cachedEmail ?? '',
          );
        }
        _authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
          _currentUser = user;
          if (user != null) {
            _cachedUid = user.uid;
            _cachedEmail = user.email;
          }
          notifyListeners();
        });
      }
    } catch (_) {
      _firebaseAvailable = false;
      _currentUser = null;
    }

    _initialized = true;
    notifyListeners();
  }

  /// Helper used in unit/widget tests to simulate a signed-in local session.
  @visibleForTesting
  Future<void> setLocalSessionForTest({
    required String uid,
    required String email,
  }) async {
    await _persistSession(uid, email);
    _initialized = true;
    notifyListeners();
  }

  Future<bool> register({
    required String email,
    required String password,
  }) async {
    if (!_firebaseAvailable) {
      _error = 'Firebase belum aktif di build ini. Pastikan google-services.json terpasang.';
      notifyListeners();
      return false;
    }
    _isBusy = true;
    _error = null;
    notifyListeners();
    try {
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      _currentUser = cred.user;
      if (_currentUser != null) {
        await _prepareLocalDbForAccount(_currentUser!.uid);
        final resolvedEmail = _currentUser!.email ?? email.trim();
        await _persistSession(_currentUser!.uid, resolvedEmail);
        await _settingsRepository.upsertUserProfile(
          uid: _currentUser!.uid,
          email: resolvedEmail,
          displayName: _currentUser!.displayName,
        );
      }
      return _currentUser != null;
    } on FirebaseAuthException catch (e) {
      _error = _friendlyAuthError(e);
      return false;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    if (!_firebaseAvailable) {
      _error = 'Firebase belum aktif di build ini. Pastikan google-services.json terpasang.';
      notifyListeners();
      return false;
    }
    _isBusy = true;
    _error = null;
    notifyListeners();
    try {
      final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      _currentUser = cred.user;
      if (_currentUser != null) {
        await _prepareLocalDbForAccount(_currentUser!.uid);
        final resolvedEmail = _currentUser!.email ?? email.trim();
        await _persistSession(_currentUser!.uid, resolvedEmail);
        await _settingsRepository.upsertUserProfile(
          uid: _currentUser!.uid,
          email: resolvedEmail,
          displayName: _currentUser!.displayName,
        );
      }
      return _currentUser != null;
    } on FirebaseAuthException catch (e) {
      _error = _friendlyAuthError(e);
      return false;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<bool> sendPasswordReset(String email) async {
    if (!_firebaseAvailable) {
      _error = 'Firebase belum aktif.';
      notifyListeners();
      return false;
    }
    _isBusy = true;
    _error = null;
    notifyListeners();
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email.trim());
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _friendlyAuthError(e);
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Links any existing local-only transactions & categories to the signed-in user
  /// and marks them pending synchronization.
  Future<int> linkLocalDataToCurrentAccount() async {
    final activeUid = uid;
    if (activeUid == null) return 0;
    final catCount = await _catRepository.assignUserIdToLocalRecords(activeUid);
    final txCount = await _txRepository.assignUserIdToLocalRecords(activeUid);
    return catCount + txCount;
  }

  /// Clears local account-scoped cache and logs out of Firebase Auth so switching
  /// to a new/different account never carries over the previous account's data.
  /// All synced data remains safely backed up in Cloud Firestore for this account.
  Future<void> logout() async {
    _isBusy = true;
    notifyListeners();
    try {
      if (_firebaseAvailable) {
        await FirebaseAuth.instance.signOut();
      }
      await _settingsRepository.clearAccountScopedData();
      _currentUser = null;
      _cachedUid = null;
      _cachedEmail = null;
      await _settingsRepository.deleteSetting('active_uid');
      await _settingsRepository.deleteSetting('active_email');
      await _settingsRepository.deleteSetting('last_owner_uid');
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Ensures local SQLite cache does not contain records from another account.
  Future<void> _prepareLocalDbForAccount(String newUid) async {
    final lastOwner = await _settingsRepository.getSetting('last_owner_uid');
    if (lastOwner != null && lastOwner.isNotEmpty && lastOwner != newUid) {
      await _settingsRepository.clearAccountScopedData();
    }
  }

  void clearError() {
    if (_error != null) {
      _error = null;
      notifyListeners();
    }
  }

  Future<void> _persistSession(String uid, String email) async {
    _cachedUid = uid;
    _cachedEmail = email;
    await _settingsRepository.setSetting('active_uid', uid);
    await _settingsRepository.setSetting('active_email', email);
    await _settingsRepository.setSetting('last_owner_uid', uid);
  }

  String _friendlyAuthError(FirebaseAuthException e) {
    return switch (e.code) {
      'user-not-found' => 'Akun tidak ditemukan.',
      'wrong-password' || 'invalid-credential' => 'Email atau kata sandi salah.',
      'email-already-in-use' => 'Email sudah terdaftar. Silakan masuk.',
      'weak-password' => 'Kata sandi terlalu lemah (minimal 6 karakter).',
      'invalid-email' => 'Format email tidak valid.',
      'network-request-failed' =>
        'Tidak ada koneksi internet. Login/daftar pertama kali memerlukan internet.',
      _ => e.message ?? 'Gagal autentikasi (${e.code}).',
    };
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}
