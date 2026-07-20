import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:avm_app/core/widgets/custom_card.dart';
import 'package:avm_app/modules/personal_finance/models/transaction.dart';
import 'package:avm_app/modules/personal_finance/providers/finance_provider.dart';
import 'package:avm_app/modules/personal_finance/screens/add_transaction_screen.dart';
import 'package:avm_app/modules/settings/providers/settings_provider.dart';

import 'package:avm_app/modules/personal_finance/screens/scan_pay_screen.dart';

class FinanceScreen extends ConsumerStatefulWidget {
  const FinanceScreen({super.key});

  @override
  ConsumerState<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends ConsumerState<FinanceScreen> {
  String _selectedFilterType = 'All'; // 'All', 'income', 'expense'
  String _selectedAccountType = 'All'; // 'All', 'Cash', 'Bank', 'UPI'

  @override
  Widget build(BuildContext context) {
    final financeState = ref.watch(financeProvider);
    final settings = ref.watch(settingsProvider);
    
    final theme = Theme.of(context);
    final cur = settings.currency;

    // Filtered transaction list
    final filteredTxs = financeState.transactions.where((tx) {
      final matchesType = _selectedFilterType == 'All' || tx.type == _selectedFilterType;
      final matchesAccount = _selectedAccountType == 'All' || tx.account == _selectedAccountType;
      return matchesType && matchesAccount;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('PERSONAL FINANCE'),
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_scanner),
            tooltip: 'Scan & Pay via UPI',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ScanPayScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AddTransactionScreen()),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter Chips row
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip('All Types', 'All', true),
                  const SizedBox(width: 8),
                  _buildFilterChip('Inflow', 'income', true),
                  const SizedBox(width: 8),
                  _buildFilterChip('Outflow', 'expense', true),
                  const SizedBox(width: 16),
                  _buildFilterChip('All Accounts', 'All', false),
                  const SizedBox(width: 8),
                  _buildFilterChip('Cash', 'Cash', false),
                  const SizedBox(width: 8),
                  _buildFilterChip('Bank', 'Bank', false),
                  const SizedBox(width: 8),
                  _buildFilterChip('UPI', 'UPI', false),
                ],
              ),
            ),
          ),

          // Visual Pie Chart of Expenses
          if (financeState.transactions.any((t) => t.type == 'expense'))
            SizedBox(
              height: 160,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: PieChart(
                        PieChartData(
                          sectionsSpace: 2,
                          centerSpaceRadius: 25,
                          sections: _generateChartSections(financeState.transactions),
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: _buildChartLegend(financeState.transactions),
                    ),
                  ],
                ),
              ),
            ),

          const Divider(),

          // Transactions List
          Expanded(
            child: filteredTxs.isEmpty
                ? const Center(child: Text('No transactions found.'))
                : ListView.builder(
                    itemCount: filteredTxs.length,
                    itemBuilder: (context, index) {
                      final tx = filteredTxs[index];
                      final isIncome = tx.type == 'income';
                      return Dismissible(
                        key: Key(tx.id.toString()),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          color: Colors.red,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        onDismissed: (direction) {
                          if (tx.id != null) {
                            ref.read(financeProvider.notifier).deleteTransaction(tx.id!);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Transaction deleted')),
                            );
                          }
                        },
                        child: Card(
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: isIncome
                                  ? Colors.green.withOpacity(0.1)
                                  : Colors.red.withOpacity(0.1),
                              child: Icon(
                                isIncome ? Icons.arrow_upward : Icons.arrow_downward,
                                color: isIncome ? Colors.green : Colors.red,
                              ),
                            ),
                            title: Text(
                              tx.category,
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: Text(
                              '${tx.date.toString().split(' ').first} - ${tx.account}\n${tx.notes ?? ""}',
                              style: const TextStyle(fontSize: 12),
                            ),
                            trailing: Text(
                              '${isIncome ? "+" : "-"}$cur${tx.amount.toStringAsFixed(2)}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: isIncome ? Colors.green : Colors.red,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddTransactionScreen()),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildFilterChip(String label, String value, bool isTypeFilter) {
    final isSelected = isTypeFilter ? _selectedFilterType == value : _selectedAccountType == value;
    final theme = Theme.of(context);

    return FilterChip(
      label: Text(
        label,
        style: TextStyle(
          color: isSelected
              ? Colors.white
              : (theme.brightness == Brightness.dark ? Colors.white70 : Colors.black87),
        ),
      ),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          if (isTypeFilter) {
            _selectedFilterType = value;
          } else {
            _selectedAccountType = value;
          }
        });
      },
      selectedColor: theme.colorScheme.primary,
      checkmarkColor: Colors.white,
    );
  }

  List<PieChartSectionData> _generateChartSections(List<PersonalTransaction> txs) {
    final expenseTxs = txs.where((t) => t.type == 'expense').toList();
    if (expenseTxs.isEmpty) return [];

    final Map<String, double> categorySums = {};
    double totalExpense = 0.0;

    for (var tx in expenseTxs) {
      categorySums[tx.category] = (categorySums[tx.category] ?? 0.0) + tx.amount;
      totalExpense += tx.amount;
    }

    final colors = [Colors.blue, Colors.red, Colors.green, Colors.orange, Colors.purple, Colors.cyan, Colors.yellow, Colors.teal];
    int colorIdx = 0;

    return categorySums.entries.map((entry) {
      final percentage = (entry.value / totalExpense) * 100;
      final color = colors[colorIdx % colors.length];
      colorIdx++;

      return PieChartSectionData(
        color: color,
        value: entry.value,
        title: '${percentage.toStringAsFixed(0)}%',
        radius: 40,
        titleStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
      );
    }).toList();
  }

  Widget _buildChartLegend(List<PersonalTransaction> txs) {
    final expenseTxs = txs.where((t) => t.type == 'expense').toList();
    final Map<String, double> categorySums = {};
    for (var tx in expenseTxs) {
      categorySums[tx.category] = (categorySums[tx.category] ?? 0.0) + tx.amount;
    }

    final colors = [Colors.blue, Colors.red, Colors.green, Colors.orange, Colors.purple, Colors.cyan, Colors.yellow, Colors.teal];
    int colorIdx = 0;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: categorySums.entries.map((entry) {
          final color = colors[colorIdx % colors.length];
          colorIdx++;
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 2.0),
            child: Row(
              children: [
                Container(width: 12, height: 12, color: color),
                const SizedBox(width: 8),
                Text(
                  '${entry.key}: ₹${entry.value.toStringAsFixed(0)}',
                  style: const TextStyle(fontSize: 11),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}
