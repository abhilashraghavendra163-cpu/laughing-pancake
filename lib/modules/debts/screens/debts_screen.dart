import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import 'package:avm_app/core/widgets/custom_card.dart';
import 'package:avm_app/modules/debts/models/debt.dart';
import 'package:avm_app/modules/debts/providers/debt_provider.dart';
import 'package:avm_app/modules/settings/providers/settings_provider.dart';

class DebtsScreen extends ConsumerStatefulWidget {
  const DebtsScreen({super.key});

  @override
  ConsumerState<DebtsScreen> createState() => _DebtsScreenState();
}

class _DebtsScreenState extends ConsumerState<DebtsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showAddDebtDialog(BuildContext context) {
    final formKey = GlobalKey<FormState>();
    final friendController = TextEditingController();
    final phoneController = TextEditingController();
    final amountController = TextEditingController();
    final notesController = TextEditingController();
    
    String debtType = 'Lent'; // 'Lent' or 'Borrowed'
    String account = 'Cash'; // 'Cash', 'Bank', 'UPI'
    DateTime? dueDate;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          title: const Text('Add Debt Record'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Friend Name
                  TextFormField(
                    controller: friendController,
                    decoration: const InputDecoration(
                      labelText: "Friend Name",
                      prefixIcon: Icon(Icons.person),
                    ),
                    validator: (val) => val == null || val.trim().isEmpty ? 'Name is required' : null,
                  ),
                  const SizedBox(height: 12),
                  
                  // Phone Number
                  TextFormField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: "Phone Number (Optional)",
                      prefixIcon: Icon(Icons.phone),
                    ),
                  ),
                  const SizedBox(height: 12),
                  
                  // Amount
                  TextFormField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: "Amount (INR)",
                      prefixIcon: Icon(Icons.currency_rupee),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) return 'Amount is required';
                      if (double.tryParse(val) == null || double.parse(val) <= 0) {
                        return 'Enter a valid amount';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),

                  // Debt Type Dropdown
                  DropdownButtonFormField<String>(
                    value: debtType,
                    decoration: const InputDecoration(labelText: 'Transaction Type'),
                    items: const [
                      DropdownMenuItem(value: 'Lent', child: Text('I Lent Money (Friend owes me)')),
                      DropdownMenuItem(value: 'Borrowed', child: Text('I Borrowed Money (I owe friend)')),
                    ],
                    onChanged: (val) {
                      if (val != null) setStateDialog(() => debtType = val);
                    },
                  ),
                  const SizedBox(height: 12),

                  // Account/Source Dropdown (Original payout method)
                  DropdownButtonFormField<String>(
                    value: account,
                    decoration: const InputDecoration(labelText: 'Payment Account (to log transaction)'),
                    items: const [
                      DropdownMenuItem(value: 'Cash', child: Text('Cash')),
                      DropdownMenuItem(value: 'Bank', child: Text('Bank')),
                      DropdownMenuItem(value: 'UPI', child: Text('UPI Wallet')),
                    ],
                    onChanged: (val) {
                      if (val != null) setStateDialog(() => account = val);
                    },
                  ),
                  const SizedBox(height: 12),

                  // Notes
                  TextFormField(
                    controller: notesController,
                    decoration: const InputDecoration(
                      labelText: "Notes / Description",
                      prefixIcon: Icon(Icons.description),
                      hintText: "e.g., for lunch, personal loan",
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Due Date Selection
                  ListTile(
                    title: const Text('Reminder Due Date', style: TextStyle(fontSize: 12)),
                    subtitle: Text(dueDate == null ? 'Not Set' : DateFormat('yyyy-MM-dd').format(dueDate!)),
                    trailing: const Icon(Icons.calendar_today, size: 18),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now().add(const Duration(days: 7)),
                        firstDate: DateTime.now(),
                        lastDate: DateTime(2030),
                      );
                      if (picked != null) {
                        setStateDialog(() => dueDate = picked);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                ref.read(debtProvider.notifier).addDebt(
                  friendName: friendController.text.trim(),
                  amount: double.parse(amountController.text.trim()),
                  type: debtType,
                  account: account,
                  phone: phoneController.text.trim().isEmpty ? null : phoneController.text.trim(),
                  notes: notesController.text.trim().isEmpty ? null : notesController.text.trim(),
                  dueDate: dueDate,
                );
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Debt transaction recorded!')),
                );
                Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _showSettleDialog(BuildContext context, Debt debt) {
    String account = 'Cash';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          title: const Text('Settle Debt'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Mark debt of ₹${debt.amount.toStringAsFixed(0)} with ${debt.friendName} as settled?'),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: account,
                decoration: const InputDecoration(labelText: 'Settled via Account'),
                items: const [
                  DropdownMenuItem(value: 'Cash', child: Text('Cash')),
                  DropdownMenuItem(value: 'Bank', child: Text('Bank')),
                  DropdownMenuItem(value: 'UPI', child: Text('UPI Wallet')),
                ],
                onChanged: (val) {
                  if (val != null) setStateDialog(() => account = val);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                ref.read(debtProvider.notifier).settleDebt(debt.id!, account);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Debt marked as settled and logged in Finance!')),
                );
                Navigator.pop(context);
              },
              child: const Text('Settle Now'),
            ),
          ],
        ),
      ),
    );
  }

  void _shareReminderWhatsApp(Debt debt) async {
    final typeText = debt.type == 'Lent' ? 'lent' : 'borrowed';
    final notesText = debt.notes != null && debt.notes!.isNotEmpty ? 'for ${debt.notes}' : '';
    final dateStr = DateFormat('yyyy-MM-dd').format(debt.date);
    
    final message = debt.type == 'Lent'
        ? "Hi ${debt.friendName}, just a friendly reminder regarding the ₹${debt.amount.toStringAsFixed(0)} you requested $notesText on $dateStr. Kindly pay back when convenient. Thank you!"
        : "Hi ${debt.friendName}, wanted to check in about settling the ₹${debt.amount.toStringAsFixed(0)} I borrowed $notesText on $dateStr. Let me know which method (GPAY/PhonePe/Cash) you prefer. Thanks!";

    final phone = debt.phone;
    if (phone != null && phone.trim().isNotEmpty) {
      var cleanPhone = phone.replaceAll(RegExp(r'\D'), '');
      if (cleanPhone.length == 10) {
        cleanPhone = '91$cleanPhone'; // Default to Indian country code
      }
      
      final url = 'whatsapp://send?phone=$cleanPhone&text=${Uri.encodeComponent(message)}';
      try {
        const platform = MethodChannel('com.avmapp/upi');
        await platform.invokeMethod('launchUrl', {'uri': url});
        return;
      } catch (e) {
        // Fallback to web links
        final webUrl = 'https://wa.me/$cleanPhone?text=${Uri.encodeComponent(message)}';
        try {
          const platform = MethodChannel('com.avmapp/upi');
          await platform.invokeMethod('launchUrl', {'uri': webUrl});
          return;
        } catch (_) {}
      }
    }

    Share.share(message);
  }

  @override
  Widget build(BuildContext context) {
    final debtState = ref.watch(debtProvider);
    final settings = ref.watch(settingsProvider);
    
    final theme = Theme.of(context);
    final cur = settings.currency;

    // Totals calculations
    final pendingLent = debtState.debts
        .where((d) => !d.isSettled && d.type == 'Lent')
        .fold(0.0, (sum, d) => sum + d.amount);
    
    final pendingBorrowed = debtState.debts
        .where((d) => !d.isSettled && d.type == 'Borrowed')
        .fold(0.0, (sum, d) => sum + d.amount);

    final netBalance = pendingLent - pendingBorrowed; // Positive means friends owe us net

    final pendingList = debtState.debts.where((d) => !d.isSettled).toList();
    final settledList = debtState.debts.where((d) => d.isSettled).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('FRIENDS & DEBTS'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: theme.colorScheme.primary,
          unselectedLabelColor: theme.brightness == Brightness.dark ? Colors.white70 : Colors.black54,
          tabs: const [
            Tab(text: 'Pending'),
            Tab(text: 'Settled'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(debtProvider.notifier).refresh(),
          ),
        ],
      ),
      body: Column(
        children: [
          // Aggregated balance cards
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
            child: Row(
              children: [
                Expanded(
                  child: CustomCard(
                    color: Colors.green.withOpacity(0.05),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('You Lent (Owed)', style: TextStyle(color: Colors.grey, fontSize: 11)),
                        const SizedBox(height: 4),
                        Text(
                          '$cur ${pendingLent.toStringAsFixed(0)}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.green),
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
                        const Text('You Borrowed', style: TextStyle(color: Colors.grey, fontSize: 11)),
                        const SizedBox(height: 4),
                        Text(
                          '$cur ${pendingBorrowed.toStringAsFixed(0)}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.red),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: CustomCard(
                    color: netBalance >= 0 ? Colors.green.withOpacity(0.05) : Colors.red.withOpacity(0.05),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Net Balance', style: TextStyle(color: Colors.grey, fontSize: 11)),
                        const SizedBox(height: 4),
                        Text(
                          '$cur ${netBalance.abs().toStringAsFixed(0)}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: netBalance >= 0 ? Colors.green : Colors.red,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildDebtList(pendingList, cur, theme),
                _buildDebtList(settledList, cur, theme),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddDebtDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildDebtList(List<Debt> list, String cur, ThemeData theme) {
    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.handshake_outlined, size: 64, color: theme.colorScheme.primary.withOpacity(0.4)),
            const SizedBox(height: 16),
            const Text('No records here', style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    final dark = theme.brightness == Brightness.dark;

    return ListView.builder(
      itemCount: list.length,
      padding: const EdgeInsets.all(8),
      itemBuilder: (context, index) {
        final d = list[index];
        final isLent = d.type == 'Lent';
        
        return Card(
          margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: isLent
                  ? Colors.green.withOpacity(0.12)
                  : Colors.red.withOpacity(0.12),
              child: Icon(
                isLent ? Icons.arrow_upward : Icons.arrow_downward,
                color: isLent ? Colors.green : Colors.red,
              ),
            ),
            title: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(d.friendName, style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(
                  '$cur ${d.amount.toStringAsFixed(0)}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isLent ? Colors.green : Colors.red,
                  ),
                ),
              ],
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text('Date: ${DateFormat('yyyy-MM-dd').format(d.date)} ${d.notes != null && d.notes!.isNotEmpty ? "\nNotes: " + d.notes! : ""}'),
                if (d.dueDate != null)
                  Text(
                    'Due: ${DateFormat('yyyy-MM-dd').format(d.dueDate!)}',
                    style: TextStyle(
                      color: d.dueDate!.isBefore(DateTime.now()) && !d.isSettled ? Colors.red : Colors.grey,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
              ],
            ),
            trailing: d.isSettled
                ? IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.grey),
                    onPressed: () {
                      ref.read(debtProvider.notifier).deleteDebt(d.id!);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Debt log deleted')),
                      );
                    },
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.share, color: Colors.blue),
                        tooltip: 'Share Reminder',
                        onPressed: () => _shareReminderWhatsApp(d),
                      ),
                      IconButton(
                        icon: const Icon(Icons.check_circle_outline, color: Colors.green),
                        tooltip: 'Mark Settled',
                        onPressed: () => _showSettleDialog(context, d),
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }
}
