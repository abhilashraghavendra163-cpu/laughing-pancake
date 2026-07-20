import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:avm_app/modules/personal_finance/models/transaction.dart';
import 'package:avm_app/modules/personal_finance/providers/finance_provider.dart';

class ScanPayScreen extends ConsumerStatefulWidget {
  const ScanPayScreen({super.key});

  @override
  ConsumerState<ScanPayScreen> createState() => _ScanPayScreenState();
}

class _ScanPayScreenState extends ConsumerState<ScanPayScreen> {
  final MobileScannerController _scannerController = MobileScannerController();
  
  bool _isScanned = false;
  String _rawScannedUri = ''; // Preserves the exact scanned QR code string (includes merchant codes)
  String _upiId = '';
  String _payeeName = '';
  String _initialAmount = '';
  String _transactionNote = '';
  
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();
  String _selectedCategory = 'Food'; // default category
  
  static const _platform = MethodChannel('com.avmapp/upi');

  @override
  void dispose() {
    _scannerController.dispose();
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_isScanned) return;

    final List<Barcode> barcodes = capture.barcodes;
    for (final barcode in barcodes) {
      final String? rawValue = barcode.rawValue;
      if (rawValue != null && rawValue.startsWith('upi://pay')) {
        _scannerController.stop();
        setState(() {
          _isScanned = true;
          _rawScannedUri = rawValue;
          _parseUpiUri(rawValue);
        });
        break;
      }
    }
  }

  void _parseUpiUri(String uriString) {
    final uri = Uri.parse(uriString);
    _upiId = uri.queryParameters['pa'] ?? '';
    _payeeName = uri.queryParameters['pn'] ?? 'Merchant';
    
    // Clean URL encoded spaces
    _payeeName = Uri.decodeComponent(_payeeName);
    
    _initialAmount = uri.queryParameters['am'] ?? '';
    _transactionNote = uri.queryParameters['tn'] ?? '';
    if (_transactionNote.isNotEmpty) {
      _transactionNote = Uri.decodeComponent(_transactionNote);
    }

    _amountController.text = _initialAmount;
    _notesController.text = _transactionNote.isNotEmpty ? _transactionNote : 'Paid via UPI QR Scan';
  }

  void _triggerPaymentAndRecord() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.parse(_amountController.text.trim());
    final note = _notesController.text.trim();
    
    String upiUrl = '';
    
    // 1. If scanned from QR, preserve all original query parameters (mc, tr, mode, signature, etc.)
    if (_rawScannedUri.isNotEmpty) {
      try {
        final originalUri = Uri.parse(_rawScannedUri);
        final params = Map<String, String>.from(originalUri.queryParameters);
        
        // Inject or update only the user specified amount and transaction note
        params['am'] = amount.toStringAsFixed(2);
        if (!params.containsKey('cu')) {
          params['cu'] = 'INR';
        }
        if (note.isNotEmpty) {
          params['tn'] = note;
        }
        
        upiUrl = originalUri.replace(queryParameters: params).toString();
      } catch (e) {
        // Fallback to basic reconstruction
        upiUrl = 'upi://pay?pa=$_upiId&pn=${Uri.encodeComponent(_payeeName)}&am=${amount.toStringAsFixed(2)}&cu=INR&tn=${Uri.encodeComponent(note)}';
      }
    } else {
      // Constructed from manual entry
      upiUrl = 'upi://pay?pa=$_upiId&pn=${Uri.encodeComponent(_payeeName)}&am=${amount.toStringAsFixed(2)}&cu=INR&tn=${Uri.encodeComponent(note)}';
    }

    // 2. Launch native Android payment chooser
    try {
      final bool result = await _platform.invokeMethod('launchUpi', {'uri': upiUrl});
      if (result) {
        // 3. Log expense transaction in SQLite
        final expenseTx = PersonalTransaction(
          amount: amount,
          type: 'expense',
          category: _selectedCategory,
          date: DateTime.now(),
          notes: 'Paid to $_payeeName ($note)',
          account: 'UPI', // Auto-recorded as UPI wallet payment
        );

        await ref.read(financeProvider.notifier).addTransaction(expenseTx);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Payment launched and recorded as ₹$amount expense!')),
          );
          Navigator.pop(context);
        }
      }
    } on PlatformException catch (e) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Payment Interface Error'),
            content: Text('Could not open payment apps: ${e.message}'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
            ],
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final financeState = ref.watch(financeProvider);
    final expenseCategories = financeState.categories
        .where((c) => c.type == 'expense')
        .map((c) => c.name)
        .toList();

    if (!expenseCategories.contains(_selectedCategory) && expenseCategories.isNotEmpty) {
      _selectedCategory = expenseCategories.first;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan & Pay via UPI'),
      ),
      body: _isScanned ? _buildConfirmationForm(theme, expenseCategories) : _buildScannerView(theme),
    );
  }

  Widget _buildScannerView(ThemeData theme) {
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.all(16.0),
          child: Text(
            'Point the camera at any store UPI QR code to make a payment.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey, fontSize: 13),
          ),
        ),
        Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: theme.colorScheme.primary, width: 2),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: MobileScanner(
                controller: _scannerController,
                onDetect: _onDetect,
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(24.0),
          child: OutlinedButton.icon(
            onPressed: () {
              // Simulator / Manual fallback trigger
              setState(() {
                _isScanned = true;
                _rawScannedUri = '';
                _upiId = 'abhilash@upi';
                _payeeName = 'Abhilash (UPI Merchant)';
                _amountController.text = '';
                _notesController.text = 'Manual Quick Pay';
              });
            },
            icon: const Icon(Icons.keyboard),
            label: const Text('Enter Details Manually'),
          ),
        ),
      ],
    );
  }

  Widget _buildConfirmationForm(ThemeData theme, List<String> categories) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                color: theme.colorScheme.primary.withOpacity(0.08),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'PAYEE DETAILS',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Colors.blueGrey),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _payeeName,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'UPI ID: $_upiId',
                        style: const TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Amount Input
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                decoration: const InputDecoration(
                  labelText: 'Amount to Pay (INR)',
                  prefixIcon: Icon(Icons.currency_rupee, size: 24),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Enter amount';
                  if (double.tryParse(val) == null || double.parse(val) <= 0) {
                    return 'Enter a valid payment amount';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Category dropdown
              DropdownButtonFormField<String>(
                value: _selectedCategory,
                decoration: const InputDecoration(
                  labelText: 'Expense Category',
                  prefixIcon: Icon(Icons.category),
                ),
                items: categories.map((cat) {
                  return DropdownMenuItem(value: cat, child: Text(cat));
                }).toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() {
                      _selectedCategory = val;
                    });
                  }
                },
              ),
              const SizedBox(height: 16),

              // Notes Input
              TextFormField(
                controller: _notesController,
                decoration: const InputDecoration(
                  labelText: 'Description / Note',
                  prefixIcon: Icon(Icons.description),
                ),
              ),
              const SizedBox(height: 32),

              // Trigger Chooser button
              ElevatedButton.icon(
                onPressed: _triggerPaymentAndRecord,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                icon: const Icon(Icons.payment),
                label: const Text(
                  'PAY NOW & RECORD EXPENSE',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ),
              const SizedBox(height: 12),
              
              TextButton(
                onPressed: () {
                  setState(() {
                    _isScanned = false;
                  });
                  _scannerController.start();
                },
                child: const Text('Cancel & Rescan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
