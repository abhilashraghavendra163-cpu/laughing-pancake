import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:avm_app/modules/business/providers/business_provider.dart';
import 'package:avm_app/modules/settings/providers/settings_provider.dart';

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final businessState = ref.watch(businessProvider);
    final settings = ref.watch(settingsProvider);
    
    final theme = Theme.of(context);
    final cur = settings.currency;

    // Run report compilation engines
    final plData = ref.read(businessProvider.notifier).calculateProfitAndLoss();
    final bsData = ref.read(businessProvider.notifier).calculateBalanceSheet();

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('FINANCIAL REPORTS'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Trial Balance'),
              Tab(text: 'Profit & Loss'),
              Tab(text: 'Balance Sheet'),
            ],
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,
          ),
        ),
        body: TabBarView(
          children: [
            _buildTrialBalance(businessState.accounts, cur, theme),
            _buildProfitAndLoss(plData, cur, theme),
            _buildBalanceSheet(bsData, cur, theme),
          ],
        ),
      ),
    );
  }

  Widget _buildTrialBalance(List<dynamic> accounts, String cur, ThemeData theme) {
    double totalDebits = 0.0;
    double totalCredits = 0.0;

    final rows = accounts.map((acc) {
      final balance = acc.balance as double;
      final type = acc.type as String;
      
      double debit = 0.0;
      double credit = 0.0;

      // Asset & Expense: Debit balance if positive, Credit if negative
      // Liability, Equity, Revenue: Credit balance if positive, Debit if negative
      if (type == 'Asset' || type == 'Expense') {
        if (balance >= 0) {
          debit = balance;
        } else {
          credit = balance.abs();
        }
      } else {
        if (balance >= 0) {
          credit = balance;
        } else {
          debit = balance.abs();
        }
      }

      totalDebits += debit;
      totalCredits += credit;

      return DataRow(cells: [
        DataCell(Text(acc.name, style: const TextStyle(fontWeight: FontWeight.bold))),
        DataCell(Text(acc.code)),
        DataCell(Text(debit > 0 ? '$cur${debit.toStringAsFixed(0)}' : '-')),
        DataCell(Text(credit > 0 ? '$cur${credit.toStringAsFixed(0)}' : '-')),
      ]);
    }).toList();

    return Padding(
      padding: const EdgeInsets.all(12.0),
      child: ListView(
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8.0),
            child: Text(
              'TRIAL BALANCE SHEET',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.blueGrey),
              textAlign: TextAlign.center,
            ),
          ),
          DataTable(
            columns: const [
              DataColumn(label: Text('Account Name', style: TextStyle(fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Code', style: TextStyle(fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Debit', style: TextStyle(fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Credit', style: TextStyle(fontWeight: FontWeight.bold))),
            ],
            rows: rows,
          ),
          const Divider(thickness: 2),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('TOTALS:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                Row(
                  children: [
                    Text(
                      'Debits: $cur${totalDebits.toStringAsFixed(0)}',
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green, fontSize: 14),
                    ),
                    const SizedBox(width: 16),
                    Text(
                      'Credits: $cur${totalCredits.toStringAsFixed(0)}',
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue, fontSize: 14),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfitAndLoss(Map<String, dynamic> data, String cur, ThemeData theme) {
    final revenues = data['revenues'] as List<dynamic>;
    final expenses = data['expenses'] as List<dynamic>;
    final totalRevenue = data['totalRevenue'] as double;
    final totalExpense = data['totalExpense'] as double;
    final netProfit = data['netProfit'] as double;

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: ListView(
        children: [
          const Text('PROFIT AND LOSS ACCOUNT STATEMENT', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.blueGrey), textAlign: TextAlign.center),
          const SizedBox(height: 16),
          
          // Revenues Group
          _buildReportSectionTitle('REVENUES / BUSINESS INFLOWS'),
          ...revenues.map((item) => _buildReportLine(item['name'] as String, item['balance'] as double, cur)),
          _buildReportSummaryLine('TOTAL REVENUE:', totalRevenue, cur, isSuccessColor: true),
          const SizedBox(height: 20),

          // Expenses Group
          _buildReportSectionTitle('OPERATING EXPENSES'),
          ...expenses.map((item) => _buildReportLine(item['name'] as String, item['balance'] as double, cur)),
          _buildReportSummaryLine('TOTAL EXPENSES:', totalExpense, cur, isSuccessColor: false),
          const Divider(thickness: 2),

          // Net Profit
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('NET SURPLUS / PROFIT:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Text(
                  '$cur ${netProfit.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: netProfit >= 0 ? Colors.green.shade800 : Colors.red.shade800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBalanceSheet(Map<String, dynamic> data, String cur, ThemeData theme) {
    final assets = data['assets'] as List<dynamic>;
    final liabilities = data['liabilities'] as List<dynamic>;
    final equity = data['equity'] as List<dynamic>;
    
    final totalAssets = data['totalAssets'] as double;
    final totalLiabilities = data['totalLiabilities'] as double;
    final totalEquity = data['totalEquity'] as double;
    final totalEquityAndLiabilities = data['totalEquityAndLiabilities'] as double;

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: ListView(
        children: [
          const Text('BALANCE SHEET STATEMENT', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.blueGrey), textAlign: TextAlign.center),
          const SizedBox(height: 16),
          
          // Assets Group
          _buildReportSectionTitle('ASSETS (WHAT YOU OWN)'),
          ...assets.map((item) => _buildReportLine(item['name'] as String, item['balance'] as double, cur)),
          _buildReportSummaryLine('TOTAL ASSETS:', totalAssets, cur, isSuccessColor: true),
          const SizedBox(height: 24),

          // Liabilities Group
          _buildReportSectionTitle('LIABILITIES (WHAT YOU OWE)'),
          ...liabilities.map((item) => _buildReportLine(item['name'] as String, item['balance'] as double, cur)),
          _buildReportSummaryLine('TOTAL LIABILITIES:', totalLiabilities, cur, isSuccessColor: false),
          const SizedBox(height: 16),

          // Equity Group
          _buildReportSectionTitle("OWNER'S EQUITY / RETAINED SAVINGS"),
          ...equity.map((item) => _buildReportLine(item['name'] as String, item['balance'] as double, cur)),
          _buildReportSummaryLine('TOTAL EQUITY:', totalEquity, cur, isSuccessColor: true),
          const Divider(thickness: 2),

          // Verify Equation
          _buildReportSummaryLine('TOTAL EQUITY AND LIABILITIES:', totalEquityAndLiabilities, cur, isSuccessColor: true),
          const SizedBox(height: 12),
          
          // Balance Validation Indicator
          if ((totalAssets - totalEquityAndLiabilities).abs() < 0.01)
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: Colors.green.withOpacity(0.08), borderRadius: BorderRadius.circular(8)),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle, color: Colors.green, size: 18),
                  SizedBox(width: 8),
                  Text('Balance Sheet Equation Balanced (Assets = Liabilities + Equity)', style: TextStyle(color: Colors.green, fontSize: 11, fontWeight: FontWeight.bold)),
                ],
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: Colors.orange.withOpacity(0.08), borderRadius: BorderRadius.circular(8)),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.warning, color: Colors.orange, size: 18),
                  SizedBox(width: 8),
                  Text('Imbalance in Accounts Ledger Equations. Verify posting entries.', style: TextStyle(color: Colors.orange, fontSize: 11, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildReportSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0, top: 12.0),
      child: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.blueGrey, letterSpacing: 0.5),
      ),
    );
  }

  Widget _buildReportLine(String name, double amount, String cur) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(name, style: const TextStyle(fontSize: 13)),
          Text('$cur ${amount.toStringAsFixed(0)}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildReportSummaryLine(String name, double total, String cur, {required bool isSuccessColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          Text(
            '$cur ${total.toStringAsFixed(0)}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: isSuccessColor ? Colors.green.shade800 : Colors.red.shade800,
            ),
          ),
        ],
      ),
    );
  }
}
