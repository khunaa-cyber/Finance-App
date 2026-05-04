import 'dart:async';
import 'package:flutter/material.dart';
import '../models/transaction_model.dart';
import '../services/firebase_service.dart';

class TransactionProvider extends ChangeNotifier {
  final FirebaseService _firebaseService = FirebaseService();

  List<TransactionModel> _transactions = [];
  bool _isLoading = false;
  StreamSubscription? _subscription;

  List<TransactionModel> get transactions => _transactions;
  bool get isLoading => _isLoading;

  /// Орлогын гүйлгээнүүд
  List<TransactionModel> get incomeTransactions => _transactions
      .where((t) => t.type == TransactionType.income)
      .toList();

  /// Зарлагын гүйлгээнүүд
  List<TransactionModel> get expenseTransactions => _transactions
      .where((t) => t.type == TransactionType.expense)
      .toList();

  /// Гүйлгээнүүдийг сонсож эхлэх
  void listenToTransactions(String userId) {
    _isLoading = true;
    notifyListeners();

    _subscription?.cancel();
    _subscription = _firebaseService.getTransactions(userId).listen(
      (transactions) {
        _transactions = transactions;
        _isLoading = false;
        notifyListeners();
      },
      onError: (error) {
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  /// Гүйлгээ нэмэх
  Future<bool> addTransaction({
    required String userId,
    required String title,
    required double amount,
    required TransactionType type,
    required String category,
    String? description,
    required DateTime date,
  }) async {
    try {
      final transaction = TransactionModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        userId: userId,
        title: title,
        amount: amount,
        type: type,
        category: category,
        description: description,
        date: date,
      );

      await _firebaseService.addTransaction(transaction);
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Түрийвч цэнэглэх
  Future<bool> topUpWallet(String userId, double amount) async {
    try {
      await _firebaseService.topUpWallet(userId, amount);
      return true;
    } catch (e) {
      return false;
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
