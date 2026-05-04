import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';
import '../models/transaction_model.dart';

class FirebaseService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ============ AUTH ============

  User? get currentUser => _auth.currentUser;
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Бүртгүүлэх
  Future<UserModel> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    final user = UserModel(
      uid: credential.user!.uid,
      fullName: fullName,
      email: email,
      balance: 0.0,
      totalIncome: 0.0,
      totalExpense: 0.0,
    );

    await _firestore
        .collection('users')
        .doc(user.uid)
        .set(user.toFirestore());

    return user;
  }

  /// Нэвтрэх
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );

    return await getUser(credential.user!.uid);
  }

  /// Гарах
  Future<void> logout() async {
    await _auth.signOut();
  }

  // ============ USER ============

  /// Хэрэглэгчийн мэдээлэл авах
  Future<UserModel> getUser(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    if (!doc.exists) {
      throw Exception('Хэрэглэгч олдсонгүй');
    }
    return UserModel.fromFirestore(doc);
  }

  /// Хэрэглэгчийн мэдээлэл шинэчлэх
  Future<void> updateUser(UserModel user) async {
    await _firestore
        .collection('users')
        .doc(user.uid)
        .update(user.toFirestore());
  }

  /// Хэрэглэгчийн stream
  Stream<UserModel> userStream(String uid) {
    return _firestore
        .collection('users')
        .doc(uid)
        .snapshots()
        .map((doc) => UserModel.fromFirestore(doc));
  }

  // ============ TRANSACTIONS ============

  /// Гүйлгээ нэмэх
  Future<void> addTransaction(TransactionModel transaction) async {
    // Гүйлгээ хадгалах
    await _firestore
        .collection('transactions')
        .doc(transaction.id)
        .set(transaction.toFirestore());

    // Хэрэглэгчийн balance шинэчлэх
    final userDoc =
        await _firestore.collection('users').doc(transaction.userId).get();
    final user = UserModel.fromFirestore(userDoc);

    double newBalance;
    double newIncome = user.totalIncome;
    double newExpense = user.totalExpense;

    if (transaction.type == TransactionType.income) {
      newBalance = user.balance + transaction.amount;
      newIncome += transaction.amount;
    } else {
      newBalance = user.balance - transaction.amount;
      newExpense += transaction.amount;
    }

    await _firestore.collection('users').doc(transaction.userId).update({
      'balance': newBalance,
      'totalIncome': newIncome,
      'totalExpense': newExpense,
    });
  }

  /// Гүйлгээний жагсаалт авах
  Stream<List<TransactionModel>> getTransactions(String userId) {
    return _firestore
        .collection('transactions')
        .where('userId', isEqualTo: userId)
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => TransactionModel.fromFirestore(doc))
            .toList());
  }

  /// Сүүлийн N гүйлгээ
  Stream<List<TransactionModel>> getRecentTransactions(
      String userId, int limit) {
    return _firestore
        .collection('transactions')
        .where('userId', isEqualTo: userId)
        .orderBy('date', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => TransactionModel.fromFirestore(doc))
            .toList());
  }

  // ============ WALLET ============

  /// Түрийвч цэнэглэх
  Future<void> topUpWallet(String userId, double amount) async {
    final transaction = TransactionModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: userId,
      title: 'Цэнэглэлт',
      amount: amount,
      type: TransactionType.income,
      category: 'Цэнэглэлт',
      date: DateTime.now(),
    );

    await addTransaction(transaction);
  }
}
