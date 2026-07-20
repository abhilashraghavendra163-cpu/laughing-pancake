import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:avm_app/core/database/db_helper.dart';
import 'package:avm_app/modules/personal_finance/models/category.dart';
import 'package:avm_app/modules/personal_finance/models/transaction.dart';

class FinanceState {
  final List<Category> categories;
  final List<PersonalTransaction> transactions;
  final bool isLoading;
  final double cashBalance;
  final double bankBalance;
  final double upiBalance;

  FinanceState({
    this.categories = const [],
    this.transactions = const [],
    this.isLoading = false,
    this.cashBalance = 0.0,
    this.bankBalance = 0.0,
    this.upiBalance = 0.0,
  });

  double get netWorth => cashBalance + bankBalance + upiBalance;

  FinanceState copyWith({
    List<Category>? categories,
    List<PersonalTransaction>? transactions,
    bool? isLoading,
    double? cashBalance,
    double? bankBalance,
    double? upiBalance,
  }) {
    return FinanceState(
      categories: categories ?? this.categories,
      transactions: transactions ?? this.transactions,
      isLoading: isLoading ?? this.isLoading,
      cashBalance: cashBalance ?? this.cashBalance,
      bankBalance: bankBalance ?? this.bankBalance,
      upiBalance: upiBalance ?? this.upiBalance,
    );
  }
}

class FinanceNotifier extends StateNotifier<FinanceState> {
  final _dbHelper = DatabaseHelper.instance;

  FinanceNotifier() : super(FinanceState()) {
    refresh();
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true);
    
    final db = await _dbHelper.database;
    
    // Load categories
    final List<Map<String, dynamic>> categoryMaps = await db.query('categories');
    final categories = categoryMaps.map((m) => Category.fromMap(m)).toList();
    
    // Load transactions
    final List<Map<String, dynamic>> transMaps = await db.query(
      'personal_transactions',
      orderBy: 'date DESC',
    );
    final transactions = transMaps.map((m) => PersonalTransaction.fromMap(m)).toList();
    
    // Calculate balances
    double cash = 0.0;
    double bank = 0.0;
    double upi = 0.0;
    
    for (var tx in transactions) {
      final amount = tx.type == 'income' ? tx.amount : -tx.amount;
      if (tx.account == 'Cash') {
        cash += amount;
      } else if (tx.account == 'Bank') {
        bank += amount;
      } else if (tx.account == 'UPI') {
        upi += amount;
      }
    }

    state = FinanceState(
      categories: categories,
      transactions: transactions,
      isLoading: false,
      cashBalance: cash,
      bankBalance: bank,
      upiBalance: upi,
    );
  }

  Future<void> addTransaction(PersonalTransaction transaction) async {
    final db = await _dbHelper.database;
    await db.insert('personal_transactions', transaction.toMap());
    await refresh();
  }

  Future<void> deleteTransaction(int id) async {
    final db = await _dbHelper.database;
    await db.delete(
      'personal_transactions',
      where: 'id = ?',
      whereArgs: [id],
    );
    await refresh();
  }

  Future<void> addCategory(Category category) async {
    final db = await _dbHelper.database;
    await db.insert('categories', category.toMap());
    await refresh();
  }
  
  Future<void> deleteCategory(int id) async {
    final db = await _dbHelper.database;
    await db.delete(
      'categories',
      where: 'id = ?',
      whereArgs: [id],
    );
    await refresh();
  }
}

final financeProvider = StateNotifierProvider<FinanceNotifier, FinanceState>((ref) {
  return FinanceNotifier();
});
