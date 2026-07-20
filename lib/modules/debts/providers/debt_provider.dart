import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:avm_app/core/database/db_helper.dart';
import 'package:avm_app/modules/debts/models/debt.dart';
import 'package:avm_app/modules/personal_finance/providers/finance_provider.dart';
import 'package:avm_app/modules/personal_finance/models/transaction.dart';

class DebtState {
  final List<Debt> debts;
  final bool isLoading;

  DebtState({this.debts = const [], this.isLoading = false});

  DebtState copyWith({List<Debt>? debts, bool? isLoading}) {
    return DebtState(
      debts: debts ?? this.debts,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class DebtNotifier extends StateNotifier<DebtState> {
  final Ref _ref;
  final _dbHelper = DatabaseHelper.instance;

  DebtNotifier(this._ref) : super(DebtState()) {
    refresh();
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true);
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'debts',
      orderBy: 'is_settled ASC, date DESC',
    );
    final debts = maps.map((m) => Debt.fromMap(m)).toList();
    state = DebtState(debts: debts, isLoading: false);
  }

  Future<void> addDebt({
    required String friendName,
    required double amount,
    required String type, // 'Lent' or 'Borrowed'
    required String account, // 'Cash', 'Bank', 'UPI'
    String? phone,
    String? notes,
    DateTime? dueDate,
  }) async {
    final db = await _dbHelper.database;
    final now = DateTime.now();

    final debt = Debt(
      friendName: friendName,
      phone: phone,
      amount: amount,
      type: type,
      date: now,
      notes: notes,
      dueDate: dueDate,
      isSettled: false,
    );

    await db.insert('debts', debt.toMap());

    // Auto-create matching personal transaction
    final isLent = type == 'Lent';
    final financeTx = PersonalTransaction(
      amount: amount,
      type: isLent ? 'expense' : 'income',
      category: isLent ? 'Lent to Friends' : 'Borrowed from Friends',
      date: now,
      notes: '${isLent ? "Lent to" : "Borrowed from"}: $friendName ${notes != null && notes.isNotEmpty ? "($notes)" : ""}',
      account: account,
    );
    
    await _ref.read(financeProvider.notifier).addTransaction(financeTx);
    await refresh();
  }

  Future<void> settleDebt(int id, String account) async {
    final db = await _dbHelper.database;
    
    // 1. Fetch debt details
    final List<Map<String, dynamic>> maps = await db.query(
      'debts',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return;
    
    final debt = Debt.fromMap(maps.first);
    if (debt.isSettled) return;

    // 2. Mark as settled in DB
    await db.update(
      'debts',
      {'is_settled': 1},
      where: 'id = ?',
      whereArgs: [id],
    );

    // 3. Auto-create matching personal transaction to settle balance
    final wasLent = debt.type == 'Lent';
    final now = DateTime.now();

    final financeTx = PersonalTransaction(
      amount: debt.amount,
      type: wasLent ? 'income' : 'expense',
      category: wasLent ? 'Debt Recovered' : 'Debt Paid Back',
      date: now,
      notes: 'Settled outstanding ${wasLent ? "lent amount" : "borrowed amount"} with ${debt.friendName}',
      account: account,
    );

    await _ref.read(financeProvider.notifier).addTransaction(financeTx);
    await refresh();
  }

  Future<void> deleteDebt(int id) async {
    final db = await _dbHelper.database;
    await db.delete(
      'debts',
      where: 'id = ?',
      whereArgs: [id],
    );
    await refresh();
  }
}

final debtProvider = StateNotifierProvider<DebtNotifier, DebtState>((ref) {
  return DebtNotifier(ref);
});
