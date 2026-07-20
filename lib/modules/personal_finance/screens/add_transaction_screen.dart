import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:avm_app/modules/personal_finance/models/transaction.dart';
import 'package:avm_app/modules/personal_finance/providers/finance_provider.dart';

class AddTransactionScreen extends ConsumerStatefulWidget {
  const AddTransactionScreen({super.key});

  @override
  ConsumerState<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();
  
  String _transactionType = 'expense'; // 'income' or 'expense'
  String? _selectedCategory;
  String _selectedAccount = 'Cash'; // 'Cash', 'Bank', 'UPI'
  DateTime _selectedDate = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final financeState = ref.watch(financeProvider);
    final theme = Theme.of(context);

    // Filter categories by type
    final categories = financeState.categories
        .where((cat) => cat.type == _transactionType)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Transaction'),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Income vs Expense Segmented Control
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'expense',
                      label: Text('Expense'),
                      icon: Icon(Icons.arrow_downward),
                    ),
                    ButtonSegment(
                      value: 'income',
                      label: Text('Income'),
                      icon: Icon(Icons.arrow_upward),
                    ),
                  ],
                  selected: {_transactionType},
                  onSelectionChanged: (newSelection) {
                    setState(() {
                      _transactionType = newSelection.first;
                      _selectedCategory = null; // Reset category selection
                    });
                  },
                ),
                const SizedBox(height: 20),

                // Amount Field
                TextFormField(
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Amount (INR)',
                    prefixIcon: Icon(Icons.currency_rupee),
                    hintText: '0.00',
                  ),
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'Please enter an amount';
                    }
                    if (double.tryParse(val) == null || double.parse(val) <= 0) {
                      return 'Please enter a valid amount';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Category Dropdown
                DropdownButtonFormField<String>(
                  value: _selectedCategory,
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    prefixIcon: Icon(Icons.category),
                  ),
                  items: categories.map((cat) {
                    return DropdownMenuItem<String>(
                      value: cat.name,
                      child: Text(cat.name),
                    );
                  }).toList(),
                  onChanged: (val) {
                    setState(() {
                      _selectedCategory = val;
                    });
                  },
                  validator: (val) {
                    if (val == null) {
                      return 'Please select a category';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Account Selection
                DropdownButtonFormField<String>(
                  value: _selectedAccount,
                  decoration: const InputDecoration(
                    labelText: 'Account / Mode',
                    prefixIcon: Icon(Icons.account_balance_wallet),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Cash', child: Text('Cash in Hand')),
                    DropdownMenuItem(value: 'Bank', child: Text('Bank Account')),
                    DropdownMenuItem(value: 'UPI', child: Text('UPI / Wallet')),
                  ],
                  onChanged: (val) {
                    setState(() {
                      _selectedAccount = val ?? 'Cash';
                    });
                  },
                ),
                const SizedBox(height: 16),

                // Date Picker Tile
                ListTile(
                  title: Text('Date: ${_selectedDate.toString().split(' ').first}'),
                  leading: const Icon(Icons.calendar_today),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  tileColor: theme.cardTheme.color,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  onTap: () async {
                    final pickedDate = await showDatePicker(
                      context: context,
                      initialDate: _selectedDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (pickedDate != null) {
                      setState(() {
                        _selectedDate = pickedDate;
                      });
                    }
                  },
                ),
                const SizedBox(height: 16),

                // Notes Field
                TextFormField(
                  controller: _notesController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Notes',
                    prefixIcon: Icon(Icons.note),
                  ),
                ),
                const SizedBox(height: 32),

                // Save Button
                ElevatedButton(
                  onPressed: _saveTransaction,
                  child: const Text('Save Transaction'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _saveTransaction() {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.parse(_amountController.text.trim());
    final notes = _notesController.text.trim();

    final tx = PersonalTransaction(
      amount: amount,
      type: _transactionType,
      category: _selectedCategory!,
      date: _selectedDate,
      notes: notes.isEmpty ? null : notes,
      account: _selectedAccount,
    );

    ref.read(financeProvider.notifier).addTransaction(tx);
    Navigator.pop(context);
  }

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }
}
