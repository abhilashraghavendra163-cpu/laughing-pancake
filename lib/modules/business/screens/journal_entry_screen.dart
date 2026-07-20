import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:avm_app/modules/business/models/business_account.dart';
import 'package:avm_app/modules/business/models/journal_entry.dart';
import 'package:avm_app/modules/business/providers/business_provider.dart';

class JournalEntryScreen extends ConsumerStatefulWidget {
  const JournalEntryScreen({super.key});

  @override
  ConsumerState<JournalEntryScreen> createState() => _JournalEntryScreenState();
}

class _JournalEntryScreenState extends ConsumerState<JournalEntryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _narrationController = TextEditingController();
  final _vNumController = TextEditingController();
  
  DateTime _voucherDate = DateTime.now();
  String _voucherType = 'Journal'; // 'Receipt', 'Payment', 'Journal'

  // List of local items representing lines of the double-entry voucher
  final List<Map<String, dynamic>> _lines = [];

  @override
  void initState() {
    super.initState();
    // Auto-generate voucher number
    _vNumController.text = 'JV-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}';
    
    // Add two initial rows (minimum required for double-entry)
    _addNewLine();
    _addNewLine();
  }

  void _addNewLine() {
    setState(() {
      _lines.add({
        'account_id': null,
        'debit': 0.0,
        'credit': 0.0,
        'debit_controller': TextEditingController(text: ''),
        'credit_controller': TextEditingController(text: ''),
      });
    });
  }

  void _removeLine(int index) {
    if (_lines.length <= 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vouchers require at least two lines.')),
      );
      return;
    }
    setState(() {
      final line = _lines.removeAt(index);
      (line['debit_controller'] as TextEditingController).dispose();
      (line['credit_controller'] as TextEditingController).dispose();
    });
  }

  double get _totalDebit {
    return _lines.fold(0.0, (sum, line) {
      final val = double.tryParse((line['debit_controller'] as TextEditingController).text) ?? 0.0;
      return sum + val;
    });
  }

  double get _totalCredit {
    return _lines.fold(0.0, (sum, line) {
      final val = double.tryParse((line['credit_controller'] as TextEditingController).text) ?? 0.0;
      return sum + val;
    });
  }

  bool get _isBalanced => (_totalDebit - _totalCredit).abs() < 0.01 && _totalDebit > 0;

  void _saveVoucher() async {
    if (!_formKey.currentState!.validate()) return;
    
    if (!_isBalanced) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Unbalanced Entry'),
          content: Text('Double entry journals must balance. Total Debits (₹$_totalDebit) must equal Total Credits (₹$_totalCredit) and be greater than 0.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
          ],
        ),
      );
      return;
    }

    final entryLines = _lines.map((line) {
      final deb = double.tryParse((line['debit_controller'] as TextEditingController).text) ?? 0.0;
      final cred = double.tryParse((line['credit_controller'] as TextEditingController).text) ?? 0.0;
      return BusinessJournalLine(
        accountId: line['account_id'] as int,
        debit: deb,
        credit: cred,
      );
    }).toList();

    final voucher = BusinessJournal(
      date: _voucherDate,
      voucherType: _voucherType,
      voucherNumber: _vNumController.text.trim(),
      description: _narrationController.text.trim(),
      lines: entryLines,
    );

    final success = await ref.read(businessProvider.notifier).addJournalEntry(voucher);
    if (!context.mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Voucher posted successfully!')),
      );
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to save voucher. Verify details.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final businessState = ref.watch(businessProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('New Journal Voucher'),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Type & Date row
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _voucherType,
                        decoration: const InputDecoration(labelText: 'Voucher Type'),
                        items: const [
                          DropdownMenuItem(value: 'Journal', child: Text('Journal Entry')),
                          DropdownMenuItem(value: 'Receipt', child: Text('Receipt Voucher')),
                          DropdownMenuItem(value: 'Payment', child: Text('Payment Voucher')),
                        ],
                        onChanged: (val) {
                          setState(() {
                            _voucherType = val ?? 'Journal';
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ListTile(
                        title: const Text('Date', style: TextStyle(fontSize: 10)),
                        subtitle: Text(_voucherDate.toString().split(' ').first),
                        leading: const Icon(Icons.calendar_today, size: 20),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: Colors.grey.shade300),
                        ),
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _voucherDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2030),
                          );
                          if (picked != null) setState(() => _voucherDate = picked);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                
                // Voucher Number
                TextFormField(
                  controller: _vNumController,
                  decoration: const InputDecoration(labelText: 'Voucher Number / Reference'),
                  validator: (val) => val == null || val.isEmpty ? 'Reference is required' : null,
                ),
                const SizedBox(height: 12),
                
                // Narration Description
                TextFormField(
                  controller: _narrationController,
                  decoration: const InputDecoration(labelText: 'Narration / General Notes'),
                ),
                const SizedBox(height: 24),
                
                // Lines Section Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('VOUCHER JOURNAL LINES', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                    TextButton.icon(
                      onPressed: _addNewLine,
                      icon: const Icon(Icons.add),
                      label: const Text('Add Row'),
                    ),
                  ],
                ),
                const Divider(),
                
                // List of line rows
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _lines.length,
                  itemBuilder: (context, index) {
                    final line = _lines[index];
                    return _buildLineRow(index, businessState.accounts);
                  },
                ),
                const SizedBox(height: 20),
                
                // Balancing Live Box
                Card(
                  color: _isBalanced ? Colors.green.withOpacity(0.08) : Colors.orange.withOpacity(0.08),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('TOTAL DEBITS:', style: TextStyle(fontSize: 12)),
                            Text('₹${_totalDebit.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('TOTAL CREDITS:', style: TextStyle(fontSize: 12)),
                            Text('₹${_totalCredit.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          ],
                        ),
                        const Divider(),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('STATUS:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            Text(
                              _isBalanced ? 'BALANCED' : 'UNBALANCED',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: _isBalanced ? Colors.green : Colors.orange,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                
                // Post Voucher Button
                ElevatedButton(
                  onPressed: _saveVoucher,
                  child: const Text('Post Journal Voucher'),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLineRow(int index, List<BusinessAccount> accounts) {
    final line = _lines[index];
    
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        children: [
          Row(
            children: [
              // Account Selection Dropdown
              Expanded(
                flex: 4,
                child: DropdownButtonFormField<int>(
                  value: line['account_id'] as int?,
                  hint: const Text('Select Account', style: TextStyle(fontSize: 11)),
                  decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 8)),
                  items: accounts.map((acc) {
                    return DropdownMenuItem<int>(
                      value: acc.id,
                      child: Text(acc.name, style: const TextStyle(fontSize: 11)),
                    );
                  }).toList(),
                  onChanged: (val) {
                    setState(() {
                      line['account_id'] = val;
                    });
                  },
                  validator: (val) => val == null ? 'Select account' : null,
                ),
              ),
              const SizedBox(width: 8),
              
              // Debit Input
              Expanded(
                flex: 2,
                child: TextFormField(
                  controller: line['debit_controller'] as TextEditingController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Debit',
                    contentPadding: EdgeInsets.symmetric(horizontal: 8),
                  ),
                  style: const TextStyle(fontSize: 12),
                  onChanged: (val) {
                    // In a simple entry line, entering a Debit should clear Credit row
                    if (val.isNotEmpty) {
                      (line['credit_controller'] as TextEditingController).text = '';
                    }
                    setState(() {});
                  },
                ),
              ),
              const SizedBox(width: 8),
              
              // Credit Input
              Expanded(
                flex: 2,
                child: TextFormField(
                  controller: line['credit_controller'] as TextEditingController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Credit',
                    contentPadding: EdgeInsets.symmetric(horizontal: 8),
                  ),
                  style: const TextStyle(fontSize: 12),
                  onChanged: (val) {
                    if (val.isNotEmpty) {
                      (line['debit_controller'] as TextEditingController).text = '';
                    }
                    setState(() {});
                  },
                ),
              ),
              
              // Delete row button
              IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                onPressed: () => _removeLine(index),
              ),
            ],
          ),
          const Divider(thickness: 0.5, height: 16),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _narrationController.dispose();
    _vNumController.dispose();
    for (var line in _lines) {
      (line['debit_controller'] as TextEditingController).dispose();
      (line['credit_controller'] as TextEditingController).dispose();
    }
    super.dispose();
  }
}
