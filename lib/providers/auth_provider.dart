import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';
import '../services/firebase_service.dart';

class AuthProvider extends ChangeNotifier {
  final FirebaseService _firebaseService = FirebaseService();

  UserModel? _user;
  bool _isLoading = false;
  String? _errorMessage;

  UserModel? get user => _user;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isLoggedIn => _user != null;

  AuthProvider() {
    _checkAuthState();
  }

  void _checkAuthState() {
    _firebaseService.authStateChanges.listen((User? firebaseUser) async {
      if (firebaseUser != null) {
        try {
          _user = await _firebaseService.getUser(firebaseUser.uid);
          notifyListeners();
        } catch (e) {
          _user = null;
          notifyListeners();
        }
      } else {
        _user = null;
        notifyListeners();
      }
    });
  }

  /// Бүртгүүлэх
  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _user = await _firebaseService.register(
        fullName: fullName,
        email: email,
        password: password,
      );
      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _getAuthErrorMessage(e.code);
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'Алдаа гарлаа: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Нэвтрэх
  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _user = await _firebaseService.login(
        email: email,
        password: password,
      );
      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _getAuthErrorMessage(e.code);
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'Алдаа гарлаа: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Гарах
  Future<void> logout() async {
    await _firebaseService.logout();
    _user = null;
    notifyListeners();
  }

  /// Хэрэглэгчийн мэдээлэл шинэчлэх
  Future<void> refreshUser() async {
    if (_user != null) {
      _user = await _firebaseService.getUser(_user!.uid);
      notifyListeners();
    }
  }

  String _getAuthErrorMessage(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'Энэ имэйл хаяг бүртгэлтэй байна';
      case 'invalid-email':
        return 'Имэйл хаяг буруу байна';
      case 'weak-password':
        return 'Нууц үг хэт богино байна (6+ тэмдэгт)';
      case 'user-not-found':
        return 'Хэрэглэгч олдсонгүй';
      case 'wrong-password':
        return 'Нууц үг буруу байна';
      case 'invalid-credential':
        return 'Имэйл эсвэл нууц үг буруу байна';
      default:
        return 'Алдаа гарлаа: $code';
    }
  }
}
