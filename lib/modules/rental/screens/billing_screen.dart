import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:avm_app/modules/rental/models/rental_room.dart';
import 'package:avm_app/modules/rental/providers/rental_provider.dart';

class BillingScreen extends ConsumerStatefulWidget {
  final RentalRoom room;

  const BillingScreen({super.key, required this.room});

  @override
  ConsumerState<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends ConsumerState<BillingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _readingController = TextEditingController();
  final _rateController = TextEditingController();
  final _elecChargesController = TextEditingController();
  final _waterController = TextEditingController();
  final _otherController = TextEditingController();

  double _previousReading = 0.0;
  double _unitsConsumed = 0.0;
  double _elecCharges = 0.0;
  double _totalAmount = 0.0;
  bool _useManualElec = true; // Default to true as user requested manual power bill entry

  @override
  void initState() {
    super.initState();
    _previousReading = widget.room.currentReading;
    _readingController.text = ''; // Enter new reading
    _rateController.text = widget.room.ratePerUnit.toStringAsFixed(1);
    _elecChargesController.text = '';
    _waterController.text = widget.room.waterCharges > 0 ? widget.room.waterCharges.toStringAsFixed(0) : '';
    _otherController.text = widget.room.otherCharges > 0 ? widget.room.otherCharges.toStringAsFixed(0) : '';
    _calculateValues();
  }

  void _calculateValues() {
    final water = double.tryParse(_waterController.text) ?? 0.0;
    final other = double.tryParse(_otherController.text) ?? 0.0;

    setState(() {
      if (_useManualElec) {
        _elecCharges = double.tryParse(_elecChargesController.text) ?? 0.0;
        _unitsConsumed = 0.0;
      } else {
        final currReading = double.tryParse(_readingController.text) ?? _previousReading;
        final rate = double.tryParse(_rateController.text) ?? widget.room.ratePerUnit;
        _unitsConsumed = currReading >= _previousReading ? currReading - _previousReading : 0.0;
        _elecCharges = _unitsConsumed * rate;
      }
      _totalAmount = widget.room.rentAmount + _elecCharges + water + other;
    });
  }

  void _saveBill() {
    if (!_formKey.currentState!.validate()) return;

    final billingMonth = "${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}";
    final water = double.tryParse(_waterController.text.trim()) ?? 0.0;
    final other = double.tryParse(_otherController.text.trim()) ?? 0.0;
    
    double newReading = _previousReading;
    double elecCharges = 0.0;

    if (_useManualElec) {
      elecCharges = double.parse(_elecChargesController.text.trim());
    } else {
      newReading = double.parse(_readingController.text.trim());
      elecCharges = _elecCharges;
    }

    ref.read(rentalProvider.notifier).generateBill(
      roomNumber: widget.room.roomNumber,
      billingMonth: billingMonth,
      newReading: newReading,
      elecCharges: elecCharges,
      waterCharges: water,
      otherCharges: other,
    );

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Monthly bill generated successfully!')),
    );
    Navigator.pop(context); // Close billing screen
    Navigator.pop(context); // Close detail screen to refresh
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text('Billing - Room ${widget.room.roomNumber}'),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header Rent Info Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        Text(
                          'Monthly Room Rent: ₹${widget.room.rentAmount.toStringAsFixed(2)}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        const SizedBox(height: 4),
                        Text('Tenant: ${widget.room.tenantName ?? 'N/A'}'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Choice chips for calculation mode
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: const Center(child: Text('Enter Bill Manually')),
                        selected: _useManualElec,
                        onSelected: (selected) {
                          if (selected) {
                            setState(() {
                              _useManualElec = true;
                              _calculateValues();
                            });
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        label: const Center(child: Text('Use Meter Readings')),
                        selected: !_useManualElec,
                        onSelected: (selected) {
                          if (selected) {
                            setState(() {
                              _useManualElec = false;
                              _calculateValues();
                            });
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Power Bill Fields based on selection
                if (_useManualElec) ...[
                  TextFormField(
                    controller: _elecChargesController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Electricity Bill Amount (INR)',
                      prefixIcon: Icon(Icons.flash_on),
                    ),
                    onChanged: (_) => _calculateValues(),
                    validator: (val) {
                      if (val == null || val.isEmpty) {
                        return 'Please enter electricity bill amount';
                      }
                      if (double.tryParse(val) == null) {
                        return 'Enter a valid number';
                      }
                      return null;
                    },
                  ),
                ] else ...[
                  // Previous reading display
                  ListTile(
                    title: const Text('Previous Meter Reading'),
                    trailing: Text(
                      '$_previousReading kWh',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    tileColor: theme.cardTheme.color,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  const SizedBox(height: 16),

                  // Current reading field
                  TextFormField(
                    controller: _readingController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Current Meter Reading',
                      prefixIcon: Icon(Icons.flash_on),
                      suffixText: 'kWh',
                    ),
                    onChanged: (_) => _calculateValues(),
                    validator: (val) {
                      if (val == null || val.isEmpty) {
                        return 'Please enter current reading';
                      }
                      final curr = double.tryParse(val);
                      if (curr == null) {
                        return 'Enter a valid number';
                      }
                      if (curr < _previousReading) {
                        return 'Must be greater than previous reading';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Rate per unit field
                  TextFormField(
                    controller: _rateController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Custom Rate per Unit (INR)',
                      prefixIcon: Icon(Icons.currency_rupee),
                    ),
                    onChanged: (_) => _calculateValues(),
                    validator: (val) => val == null || val.isEmpty ? 'Rate is required' : null,
                  ),
                ],
                const SizedBox(height: 16),

                // Water charges
                TextFormField(
                  controller: _waterController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Water Charges (INR)',
                    prefixIcon: Icon(Icons.water_drop),
                  ),
                  onChanged: (_) => _calculateValues(),
                ),
                const SizedBox(height: 16),

                // Other charges
                TextFormField(
                  controller: _otherController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Other Miscellaneous Charges (INR)',
                    prefixIcon: Icon(Icons.add_box),
                  ),
                  onChanged: (_) => _calculateValues(),
                ),
                const SizedBox(height: 32),

                // Live Bill Calculation Breakdown Card
                Card(
                  color: theme.colorScheme.primary.withOpacity(0.08),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        const Text(
                          'LIVE BILL CALCULATION',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.blueGrey),
                        ),
                        const Divider(),
                        if (!_useManualElec)
                          _buildCalculationRow('Electricity Units:', '${_unitsConsumed.toStringAsFixed(1)} kWh'),
                        _buildCalculationRow('Electricity Charges:', '₹${_elecCharges.toStringAsFixed(2)}'),
                        _buildCalculationRow('Base Rent:', '₹${widget.room.rentAmount.toStringAsFixed(2)}'),
                        _buildCalculationRow('Water Charges:', '₹${(double.tryParse(_waterController.text) ?? 0.0).toStringAsFixed(2)}'),
                        _buildCalculationRow('Other Charges:', '₹${(double.tryParse(_otherController.text) ?? 0.0).toStringAsFixed(2)}'),
                        const Divider(),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('TOTAL AMOUNT DUE:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                            Text(
                              '₹${_totalAmount.toStringAsFixed(2)}',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: theme.colorScheme.primary),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 32),

                // Save button
                ElevatedButton(
                  onPressed: _saveBill,
                  child: const Text('Save & Generate Monthly Bill'),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCalculationRow(String label, String value) {
    final theme = Theme.of(context);
    final color = theme.brightness == Brightness.dark ? Colors.white70 : Colors.black54;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 13, color: color)),
          Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _readingController.dispose();
    _rateController.dispose();
    _elecChargesController.dispose();
    _waterController.dispose();
    _otherController.dispose();
    super.dispose();
  }
}
