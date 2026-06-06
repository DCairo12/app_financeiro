import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../data/models/news_model.dart';
import '../../data/models/transaction_model.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/firebase_repository.dart';
import '../../data/services/news_api_service.dart';

// ── Auth ──────────────────────────────────────────────────────────────────────

class AuthState {
  final UserModel? user;
  final bool isLoading;
  final String? error;
  const AuthState({this.user, this.isLoading = false, this.error});
  AuthState copyWith({UserModel? user, bool? isLoading, String? error, bool clearError = false}) =>
      AuthState(user: user ?? this.user, isLoading: isLoading ?? this.isLoading, error: clearError ? null : error ?? this.error);
  bool get isAuthenticated => user != null;
}

class AuthNotifier extends StateNotifier<AuthState> {
  final FirebaseRepository _repo;
  AuthNotifier(this._repo) : super(const AuthState());

  Future<bool> signIn(String email, String password) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final user = await _repo.signIn(email: email, password: password);
      state = state.copyWith(user: user, isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> register(String name, String email, String password) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final user = await _repo.register(name: name, email: email, password: password);
      state = state.copyWith(user: user, isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<void> signOut() async {
    await _repo.signOut();
    state = const AuthState();
  }

  void clearError() => state = state.copyWith(clearError: true);
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.watch(firebaseRepositoryProvider));
});

// ── Transactions ──────────────────────────────────────────────────────────────

enum FilterType { all, income, expense }

class TransactionsState {
  final List<TransactionModel> transactions;
  final bool isLoading;
  final String? error;
  final FilterType filter;

  const TransactionsState({this.transactions = const [], this.isLoading = false, this.error, this.filter = FilterType.all});

  TransactionsState copyWith({List<TransactionModel>? transactions, bool? isLoading, String? error, FilterType? filter, bool clearError = false}) =>
      TransactionsState(transactions: transactions ?? this.transactions, isLoading: isLoading ?? this.isLoading, error: clearError ? null : error ?? this.error, filter: filter ?? this.filter);

  List<TransactionModel> get filtered {
    switch (filter) {
      case FilterType.all: return transactions;
      case FilterType.income: return transactions.where((t) => t.isIncome).toList();
      case FilterType.expense: return transactions.where((t) => t.isExpense).toList();
    }
  }

  double get totalBalance => transactions.fold(0.0, (sum, t) => t.isIncome ? sum + t.amount : sum - t.amount);
  double get totalIncome => transactions.where((t) => t.isIncome).fold(0.0, (s, t) => s + t.amount);
  double get totalExpense => transactions.where((t) => t.isExpense).fold(0.0, (s, t) => s + t.amount);
}

class TransactionsNotifier extends StateNotifier<TransactionsState> {
  final FirebaseRepository _repo;
  final String _userId;
  TransactionsNotifier(this._repo, this._userId) : super(const TransactionsState());

  Future<void> loadTransactions() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final transactions = await _repo.getTransactions(_userId);
      state = state.copyWith(transactions: transactions, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> addTransaction({required String title, required double amount, required DateTime date, required TransactionType type, required TransactionCategory category, String? note}) async {
    const uuid = Uuid();
    final t = TransactionModel(id: uuid.v4(), userId: _userId, title: title, amount: amount, date: date, type: type, category: category, note: note);
    state = state.copyWith(transactions: [t, ...state.transactions]);
    try {
      final saved = await _repo.addTransaction(t);
      state = state.copyWith(transactions: state.transactions.map((x) => x.id == saved.id ? saved : x).toList());
    } catch (e) {
      state = state.copyWith(transactions: state.transactions.where((x) => x.id != t.id).toList(), error: 'Erro ao salvar: \$e');
    }
  }

  Future<void> deleteTransaction(String id) async {
    final backup = List<TransactionModel>.from(state.transactions);
    state = state.copyWith(transactions: state.transactions.where((t) => t.id != id).toList());
    try {
      await _repo.deleteTransaction(id);
    } catch (e) {
      state = state.copyWith(transactions: backup, error: 'Erro ao excluir');
    }
  }

  Future<void> updateTransaction(TransactionModel transaction) async {
    final backup = List<TransactionModel>.from(state.transactions);
    state = state.copyWith(transactions: state.transactions.map((t) => t.id == transaction.id ? transaction : t).toList());
    try {
      await _repo.updateTransaction(transaction);
    } catch (e) {
      state = state.copyWith(transactions: backup, error: 'Erro ao atualizar');
    }
  }

  void setFilter(FilterType filter) => state = state.copyWith(filter: filter);
  void clearError() => state = state.copyWith(clearError: true);
}

final transactionsProvider = StateNotifierProvider<TransactionsNotifier, TransactionsState>((ref) {
  final repo = ref.watch(firebaseRepositoryProvider);
  final userId = ref.watch(authProvider).user?.id ?? '';
  return TransactionsNotifier(repo, userId);
});

// ── News ──────────────────────────────────────────────────────────────────────

class NewsState {
  final List<NewsArticle> articles;
  final bool isLoading;
  final String? error;
  const NewsState({this.articles = const [], this.isLoading = false, this.error});
  NewsState copyWith({List<NewsArticle>? articles, bool? isLoading, String? error, bool clearError = false}) =>
      NewsState(articles: articles ?? this.articles, isLoading: isLoading ?? this.isLoading, error: clearError ? null : error ?? this.error);
}

class NewsNotifier extends StateNotifier<NewsState> {
  final NewsApiService _service;
  NewsNotifier(this._service) : super(const NewsState());

  Future<void> loadNews() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final articles = await _service.fetchFinanceNews();
      state = state.copyWith(articles: articles, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString().replaceAll('Exception: ', ''));
    }
  }
}

final newsProvider = StateNotifierProvider<NewsNotifier, NewsState>((ref) {
  return NewsNotifier(ref.watch(newsServiceProvider));
});
