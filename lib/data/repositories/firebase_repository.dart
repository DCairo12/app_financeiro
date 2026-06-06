import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/transaction_model.dart';
import '../models/user_model.dart';
import 'local_database.dart';

class AuthException implements Exception {
  final String message;
  AuthException(this.message);
  @override
  String toString() => message;
}

class FirebaseRepository {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final LocalDatabase _local;

  FirebaseRepository({FirebaseAuth? auth, FirebaseFirestore? firestore, LocalDatabase? local})
      : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance,
        _local = local ?? LocalDatabase();

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  Future<UserModel> signIn({required String email, required String password}) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
      final user = credential.user!;
      UserModel userModel;
      try {
        userModel = await _getUserFromFirestore(user.uid) ??
            UserModel(id: user.uid, name: user.displayName ?? email.split('@').first, email: user.email!, createdAt: DateTime.now());
      } catch (_) {
        userModel = UserModel(id: user.uid, name: user.displayName ?? email.split('@').first, email: user.email!, createdAt: DateTime.now());
      }
      return userModel;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapError(e.code));
    } catch (e) {
      throw AuthException('Erro inesperado: $e');
    }
  }

  Future<UserModel> register({required String name, required String email, required String password}) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
      final user = credential.user!;
      await user.updateDisplayName(name);
      final userModel = UserModel(id: user.uid, name: name, email: email.trim(), createdAt: DateTime.now());
      await _firestore.collection('users').doc(user.uid).set(userModel.toMap());
      await _local.upsertUser(userModel);
      return userModel;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapError(e.code));
    } catch (e) {
      throw AuthException('Erro inesperado: \$e');
    }
  }

  Future<void> signOut() => _auth.signOut();

  Future<UserModel?> _getUserFromFirestore(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (!doc.exists) return null;
      return UserModel.fromMap(doc.data()!);
    } catch (_) { return null; }
  }

  Future<List<TransactionModel>> getTransactions(String userId) async {
    try {
      final snapshot = await _firestore.collection('transactions')
          .where('userId', isEqualTo: userId)
          .get();
      final transactions = snapshot.docs
          .map((doc) => TransactionModel.fromFirestore(doc.id, doc.data()))
          .toList();
      transactions.sort((a, b) => b.date.compareTo(a.date));
      return transactions;
    } catch (e) {
      return [];
    }
  }

  Future<TransactionModel> addTransaction(TransactionModel t) async {
    await _local.upsertTransaction(t);
    try {
      await _firestore.collection('transactions').doc(t.id).set(t.toFirestore());
      final synced = t.copyWith(isSynced: true);
      await _local.upsertTransaction(synced);
      return synced;
    } catch (_) { return t; }
  }

  Future<void> deleteTransaction(String id) async {
    await _local.deleteTransaction(id);
    try { await _firestore.collection('transactions').doc(id).delete(); } catch (_) {}
  }

  Future<void> updateTransaction(TransactionModel t) async {
    await _local.upsertTransaction(t);
    try { await _firestore.collection('transactions').doc(t.id).update(t.toFirestore()); } catch (_) {}
  }

  String _mapError(String code) {
    const errors = {
      'user-not-found': 'Usuário não encontrado.',
      'wrong-password': 'Senha incorreta.',
      'invalid-credential': 'E-mail ou senha inválidos.',
      'email-already-in-use': 'Este e-mail já está em uso.',
      'weak-password': 'A senha deve ter pelo menos 6 caracteres.',
      'invalid-email': 'E-mail inválido.',
      'too-many-requests': 'Muitas tentativas. Tente mais tarde.',
      'network-request-failed': 'Sem conexão. Verifique sua internet.',
    };
    return errors[code] ?? 'Ocorreu um erro. Tente novamente.';
  }
}

final firebaseRepositoryProvider = Provider<FirebaseRepository>((ref) => FirebaseRepository());
