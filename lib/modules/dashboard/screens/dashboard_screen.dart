import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:avm_app/core/widgets/custom_card.dart';
import 'package:avm_app/modules/personal_finance/providers/finance_provider.dart';
import 'package:avm_app/modules/rental/providers/rental_provider.dart';
import 'package:avm_app/modules/tasks/providers/task_provider.dart';
import 'package:avm_app/modules/reminders/providers/reminder_provider.dart';
import 'package:avm_app/modules/settings/providers/settings_provider.dart';
import 'package:avm_app/modules/debts/providers/debt_provider.dart';
import 'package:avm_app/modules/tasks/screens/tasks_screen.dart';
import 'package:avm_app/modules/reminders/screens/reminders_screen.dart';
import 'package:avm_app/modules/debts/screens/debts_screen.dart';

import 'package:avm_app/modules/personal_finance/screens/scan_pay_screen.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final financeState = ref.watch(financeProvider);
    final rentalState = ref.watch(rentalProvider);
    final taskState = ref.watch(taskProvider);
    final reminderState = ref.watch(reminderProvider);
    final debtState = ref.watch(debtProvider);
    final settings = ref.watch(settingsProvider);
    
    final theme = Theme.of(context);
    final cur = settings.currency;

    // Calculations for Dashboard Metrics
    final double cash = financeState.cashBalance;
    final double bank = financeState.bankBalance;
    final double upi = financeState.upiBalance;
    final double totalBalance = cash + bank + upi;

    // Monthly incomes & expenses (personal finance)
    final now = DateTime.now();
    final monthlyTxs = financeState.transactions.where((tx) =>
        tx.date.year == now.year && tx.date.month == now.month);
    
    final monthlyIncome = monthlyTxs
        .where((tx) => tx.type == 'income')
        .fold(0.0, (sum, tx) => sum + tx.amount);
    
    final monthlyExpense = monthlyTxs
        .where((tx) => tx.type == 'expense')
        .fold(0.0, (sum, tx) => sum + tx.amount);

    final netSavings = monthlyIncome - monthlyExpense;

    // Salary category specific calculation
    final salaryReceived = monthlyTxs
        .where((tx) => tx.type == 'income' && tx.category.toLowerCase().contains('salary'))
        .fold(0.0, (sum, tx) => sum + tx.amount);

    // Rental Metrics
    final occupiedRoomsCount = rentalState.rooms.where((r) => r.isOccupied).length;
    final double pendingRent = rentalState.rooms
        .where((r) => r.isOccupied && r.paymentStatus == 'Pending')
        .fold(0.0, (sum, r) => sum + r.totalAmount);
    
    final double propertyIncome = rentalState.billingHistory
        .where((b) => b.paymentStatus == 'Paid' && b.billingMonth == '${now.year}-${now.month.toString().padLeft(2, '0')}')
        .fold(0.0, (sum, b) => sum + b.total);

    // Debt Metrics
    final double pendingDebtsLent = debtState.debts
        .where((d) => !d.isSettled && d.type == 'Lent')
        .fold(0.0, (sum, d) => sum + d.amount);

    // Tasks due today count
    final todayStr = now.toIso8601String().split(' ').first;
    final todayTasksCount = taskState.tasks.where((t) =>
        !t.isCompleted && t.dueDate.toIso8601String().split(' ').first == todayStr).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('AVM APP - DASHBOARD'),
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
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.read(financeProvider.notifier).refresh();
              ref.read(rentalProvider.notifier).refresh();
              ref.read(debtProvider.notifier).refresh();
              ref.read(taskProvider.notifier).refresh();
              ref.read(reminderProvider.notifier).refresh();
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Net Worth Banner Card
            CustomCard(
              gradientColors: [theme.colorScheme.primary, theme.colorScheme.tertiary],
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'CASH FLOW BALANCE (NET WORTH)',
                    style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$cur ${totalBalance.toStringAsFixed(2)}',
                    style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildBalanceSubItem('Cash', '$cur ${cash.toStringAsFixed(2)}', Icons.money_outlined),
                      _buildBalanceSubItem('Bank', '$cur ${bank.toStringAsFixed(2)}', Icons.account_balance_outlined),
                      _buildBalanceSubItem('UPI', '$cur ${upi.toStringAsFixed(2)}', Icons.qr_code_outlined),
                    ],
                  ),
                ],
              ),
            ),
            
            // Financial Summary Section Title
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Text(
                'Personal Monthly Finance (${_monthName(now.month)})',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),

            // Inflow, Outflow, Net Savings
            Row(
              children: [
                Expanded(
                  child: CustomCard(
                    color: Colors.green.withOpacity(0.05),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.arrow_upward, color: Colors.green),
                        const SizedBox(height: 8),
                        const Text('Monthly Income', style: TextStyle(color: Colors.grey, fontSize: 12)),
                        Text(
                          '$cur ${monthlyIncome.toStringAsFixed(0)}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.green),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: CustomCard(
                    color: Colors.red.withOpacity(0.05),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.arrow_downward, color: Colors.red),
                        const SizedBox(height: 8),
                        const Text('Monthly Expense', style: TextStyle(color: Colors.grey, fontSize: 12)),
                        Text(
                          '$cur ${monthlyExpense.toStringAsFixed(0)}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.red),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            Row(
              children: [
                Expanded(
                  child: CustomCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Net Savings', style: TextStyle(color: Colors.grey, fontSize: 12)),
                        const SizedBox(height: 4),
                        Text(
                          '$cur ${netSavings.toStringAsFixed(0)}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: netSavings >= 0 ? Colors.green : Colors.red,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: CustomCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Salary Received', style: TextStyle(color: Colors.grey, fontSize: 12)),
                        const SizedBox(height: 4),
                        Text(
                          '$cur ${salaryReceived.toStringAsFixed(0)}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.blue),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // Rental & Friends Loans
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Text(
                'Property & Friend Debts',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),

            Row(
              children: [
                Expanded(
                  child: CustomCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Property Income', style: TextStyle(color: Colors.grey, fontSize: 12)),
                            Icon(Icons.house, size: 16, color: Colors.orange),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '$cur ${propertyIncome.toStringAsFixed(0)}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        Text('$occupiedRoomsCount Rooms Occupied', style: const TextStyle(color: Colors.grey, fontSize: 10)),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: CustomCard(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const DebtsScreen()),
                      );
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Friend Loans (Owed)', style: TextStyle(color: Colors.grey, fontSize: 12)),
                            Icon(Icons.handshake, size: 16, color: Colors.teal),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '$cur ${pendingDebtsLent.toStringAsFixed(0)}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.green),
                        ),
                        const Text('Total due from friends', style: TextStyle(color: Colors.grey, fontSize: 10)),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            Row(
              children: [
                Expanded(
                  child: CustomCard(
                    color: pendingRent > 0 ? Colors.orange.withOpacity(0.08) : null,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Pending Tenant Rent', style: TextStyle(color: Colors.grey, fontSize: 12)),
                        const SizedBox(height: 4),
                        Text(
                          '$cur ${pendingRent.toStringAsFixed(0)}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: pendingRent > 0 ? Colors.orange : Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: CustomCard(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const TasksScreen()),
                      );
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("Today's Tasks", style: TextStyle(color: Colors.grey, fontSize: 12)),
                        const SizedBox(height: 4),
                        Text(
                          '$todayTasksCount pending',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: todayTasksCount > 0 ? Colors.deepOrange : Colors.green,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // Reminders Grid / Alerts List
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Text(
                'Upcoming Alerts & Reminders',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),

            _buildUpcomingAlerts(ref, context),
            
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildBalanceSubItem(String label, String value, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: Colors.white70, size: 18),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10)),
            Text(value, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
          ],
        ),
      ],
    );
  }

  Widget _buildUpcomingAlerts(WidgetRef ref, BuildContext context) {
    final reminderState = ref.watch(reminderProvider);
    final theme = Theme.of(context);
    
    final pendingReminders = reminderState.reminders.where((r) => !r.isCompleted).take(3).toList();

    if (pendingReminders.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16.0),
        child: Text('No upcoming alerts. You are all caught up!', style: TextStyle(color: Colors.grey)),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: pendingReminders.length,
      itemBuilder: (context, index) {
        final r = pendingReminders[index];
        final dueDays = r.dueDate.difference(DateTime.now()).inDays;
        
        return Card(
          child: ListTile(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const RemindersScreen()),
              );
            },
            leading: const CircleAvatar(
              backgroundColor: Colors.amber,
              child: Icon(Icons.warning_amber, color: Colors.black),
            ),
            title: Text(r.title, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('Due: ${r.dueDate.toString().split(' ').first} (${r.category})'),
            trailing: Chip(
              label: Text(
                dueDays == 0 ? 'Today' : (dueDays < 0 ? 'Overdue' : '$dueDays Days Left'),
                style: TextStyle(
                  color: dueDays <= 0 ? Colors.white : Colors.black87,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
              backgroundColor: dueDays <= 0 ? Colors.red : Colors.yellow.shade100,
            ),
          ),
        );
      },
    );
  }

  String _monthName(int month) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return months[month - 1];
  }
}
