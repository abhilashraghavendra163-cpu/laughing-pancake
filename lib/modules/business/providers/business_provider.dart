import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';
import 'package:avm_app/core/database/db_helper.dart';
import 'package:avm_app/modules/business/models/business_account.dart';
import 'package:avm_app/modules/business/models/journal_entry.dart';

class BusinessState {
  final List<BusinessAccount> accounts;
  final List<BusinessJournal> journals;
  final bool isLoading;

  BusinessState({
    this.accounts = const [],
    this.journals = const [],
    this.isLoading = false,
  });

  BusinessState copyWith({
    List<BusinessAccount>? accounts,
    List<BusinessJournal>? journals,
    bool? isLoading,
  }) {
    return BusinessState(
      accounts: accounts ?? this.accounts,
      journals: journals ?? this.journals,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class BusinessNotifier extends StateNotifier<BusinessState> {
  final _dbHelper = DatabaseHelper.instance;

  BusinessNotifier() : super(BusinessState()) {
    refresh();
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true);
    final db = await _dbHelper.database;

    // Load accounts
    final List<Map<String, dynamic>> accountMaps = await db.query('business_accounts');
    final accounts = accountMaps.map((m) => BusinessAccount.fromMap(m)).toList();

    // Load journals
    final List<Map<String, dynamic>> journalMaps = await db.query(
      'business_journal',
      orderBy: 'date DESC',
    );
    
    final List<BusinessJournal> journals = [];
    for (var jMap in journalMaps) {
      final id = jMap['id'] as int;
      // Load journal lines for this entry
      final List<Map<String, dynamic>> lineMaps = await db.rawQuery('''
        SELECT jl.*, ba.name as account_name 
        FROM business_journal_lines jl
        JOIN business_accounts ba ON jl.account_id = ba.id
        WHERE jl.journal_id = ?
      ''', [id]);
      
      final lines = lineMaps.map((m) => BusinessJournalLine.fromMap(m)).toList();
      journals.add(BusinessJournal.fromMap(jMap, lines: lines));
    }

    state = BusinessState(
      accounts: accounts,
      journals: journals,
      isLoading: false,
    );
  }

  Future<bool> addJournalEntry(BusinessJournal entry) async {
    // Basic verification: Debits must equal Credits
    double totalDebit = 0.0;
    double totalCredit = 0.0;
    for (var line in entry.lines) {
      totalDebit += line.debit;
      totalCredit += line.credit;
    }
    
    // Allow slight double precision rounding differences (e.g. 0.001)
    if ((totalDebit - totalCredit).abs() > 0.01) {
      return false;
    }

    final db = await _dbHelper.database;
    
    // Run everything in a single SQLite Transaction
    try {
      await db.transaction((txn) async {
        // 1. Insert Journal Voucher
        final journalId = await txn.insert('business_journal', entry.toMap());
        
        // 2. Insert lines and update account balances
        for (var line in entry.lines) {
          await txn.insert('business_journal_lines', line.toMap(journalId));
          
          // 3. Update account balance
          // Assets & Expenses: Balance = Balance + Debit - Credit
          // Liabilities, Equity, & Revenue: Balance = Balance + Credit - Debit
          final List<Map<String, dynamic>> accs = await txn.query(
            'business_accounts',
            columns: ['type', 'balance'],
            where: 'id = ?',
            whereArgs: [line.accountId],
          );
          
          if (accs.isNotEmpty) {
            final type = accs.first['type'] as String;
            final currentBal = (accs.first['balance'] as num).toDouble();
            double newBal = currentBal;
            
            if (type == 'Asset' || type == 'Expense') {
              newBal += (line.debit - line.credit);
            } else {
              newBal += (line.credit - line.debit);
            }
            
            await txn.update(
              'business_accounts',
              {'balance': newBal},
              where: 'id = ?',
              whereArgs: [line.accountId],
            );
          }
        }
      });
      
      await refresh();
      return true;
    } catch (e) {
      // Transaction will roll back automatically on error
      return false;
    }
  }

  // Get account ledger statement (all transactions affecting an account)
  Future<List<Map<String, dynamic>>> getLedgerReport(int accountId) async {
    final db = await _dbHelper.database;
    return await db.rawQuery('''
      SELECT j.date, j.voucher_type, j.voucher_number, j.description, jl.debit, jl.credit
      FROM business_journal_lines jl
      JOIN business_journal j ON jl.journal_id = j.id
      WHERE jl.account_id = ?
      ORDER BY j.date ASC
    ''', [accountId]);
  }

  // Profit and Loss report data
  Map<String, dynamic> calculateProfitAndLoss() {
    double totalRevenue = 0.0;
    double totalExpense = 0.0;
    final List<Map<String, dynamic>> revenueDetails = [];
    final List<Map<String, dynamic>> expenseDetails = [];

    for (var acc in state.accounts) {
      if (acc.type == 'Revenue') {
        totalRevenue += acc.balance;
        revenueDetails.add({'name': acc.name, 'balance': acc.balance});
      } else if (acc.type == 'Expense') {
        totalExpense += acc.balance;
        expenseDetails.add({'name': acc.name, 'balance': acc.balance});
      }
    }

    return {
      'revenues': revenueDetails,
      'expenses': expenseDetails,
      'totalRevenue': totalRevenue,
      'totalExpense': totalExpense,
      'netProfit': totalRevenue - totalExpense,
    };
  }

  // Balance Sheet report data
  Map<String, dynamic> calculateBalanceSheet() {
    double totalAssets = 0.0;
    double totalLiabilities = 0.0;
    double totalEquity = 0.0;
    final List<Map<String, dynamic>> assetDetails = [];
    final List<Map<String, dynamic>> liabilityDetails = [];
    final List<Map<String, dynamic>> equityDetails = [];

    // Calculate current net profit to incorporate into equity
    final pl = calculateProfitAndLoss();
    final netProfit = pl['netProfit'] as double;

    for (var acc in state.accounts) {
      if (acc.type == 'Asset') {
        totalAssets += acc.balance;
        assetDetails.add({'name': acc.name, 'balance': acc.balance});
      } else if (acc.type == 'Liability') {
        totalLiabilities += acc.balance;
        liabilityDetails.add({'name': acc.name, 'balance': acc.balance});
      } else if (acc.type == 'Equity') {
        totalEquity += acc.balance;
        equityDetails.add({'name': acc.name, 'balance': acc.balance});
      }
    }

    // Add net profit to equity
    totalEquity += netProfit;
    if (netProfit != 0.0) {
      equityDetails.add({'name': 'Retained Earnings (P&L)', 'balance': netProfit});
    }

    return {
      'assets': assetDetails,
      'liabilities': liabilityDetails,
      'equity': equityDetails,
      'totalAssets': totalAssets,
      'totalLiabilities': totalLiabilities,
      'totalEquity': totalEquity,
      'totalEquityAndLiabilities': totalEquity + totalLiabilities,
    };
  }
}

final businessProvider = StateNotifierProvider<BusinessNotifier, BusinessState>((ref) {
  return BusinessNotifier();
});
