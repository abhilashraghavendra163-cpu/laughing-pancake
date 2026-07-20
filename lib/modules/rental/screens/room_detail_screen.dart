import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:open_filex/open_filex.dart';
import 'package:avm_app/modules/rental/models/rental_room.dart';
import 'package:avm_app/modules/rental/providers/rental_provider.dart';
import 'package:avm_app/modules/settings/providers/settings_provider.dart';
import 'package:avm_app/core/services/pdf_service.dart';
import 'package:avm_app/core/services/bluetooth_service.dart';
import 'package:avm_app/modules/rental/screens/billing_screen.dart';

class RoomDetailScreen extends ConsumerStatefulWidget {
  final RentalRoom room;

  const RoomDetailScreen({super.key, required this.room});

  @override
  ConsumerState<RoomDetailScreen> createState() => _RoomDetailScreenState();
}

class _LockScreenState {} // dummy padding helper

class _RoomDetailScreenState extends ConsumerState<RoomDetailScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // Form controllers
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _aadhaarController;
  late TextEditingController _rentController;
  late TextEditingController _advanceController;
  late TextEditingController _meterController;
  late TextEditingController _readingController;
  late TextEditingController _rateController;
  late TextEditingController _waterController;
  late TextEditingController _otherController;

  DateTime _moveInDate = DateTime.now();
  DateTime _expiryDate = DateTime.now().add(const Duration(days: 330)); // 11 Months default

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.room.tenantName);
    _phoneController = TextEditingController(text: widget.room.phone);
    _aadhaarController = TextEditingController(text: widget.room.aadhaar);
    _rentController = TextEditingController(text: widget.room.rentAmount > 0 ? widget.room.rentAmount.toStringAsFixed(0) : '');
    _advanceController = TextEditingController(text: widget.room.advanceAmount > 0 ? widget.room.advanceAmount.toStringAsFixed(0) : '');
    _meterController = TextEditingController(text: widget.room.electricityMeterNumber);
    _readingController = TextEditingController(text: widget.room.currentReading.toStringAsFixed(1));
    _rateController = TextEditingController(text: widget.room.ratePerUnit.toStringAsFixed(1));
    _waterController = TextEditingController(text: widget.room.waterCharges.toStringAsFixed(0));
    _otherController = TextEditingController(text: widget.room.otherCharges.toStringAsFixed(0));

    if (widget.room.moveInDate != null && widget.room.moveInDate!.isNotEmpty) {
      _moveInDate = DateTime.parse(widget.room.moveInDate!);
    }
    if (widget.room.agreementExpiry != null && widget.room.agreementExpiry!.isNotEmpty) {
      _expiryDate = DateTime.parse(widget.room.agreementExpiry!);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _aadhaarController.dispose();
    _rentController.dispose();
    _advanceController.dispose();
    _meterController.dispose();
    _readingController.dispose();
    _rateController.dispose();
    _waterController.dispose();
    _otherController.dispose();
    super.dispose();
  }

  void _onboardOrUpdateTenant() {
    if (!_formKey.currentState!.validate()) return;

    final rentValue = double.tryParse(_rentController.text.trim()) ?? 0.0;

    final updatedRoom = RentalRoom(
      roomNumber: widget.room.roomNumber,
      tenantName: _nameController.text.trim(),
      phone: _phoneController.text.trim().isEmpty ? null : _phoneController.text.trim(),
      aadhaar: _aadhaarController.text.trim().isEmpty ? null : _aadhaarController.text.trim(),
      rentAmount: rentValue,
      advanceAmount: double.tryParse(_advanceController.text.trim()) ?? 0.0,
      moveInDate: _moveInDate.toIso8601String(),
      agreementExpiry: _expiryDate.toIso8601String(),
      electricityMeterNumber: _meterController.text.trim(),
      previousReading: widget.room.previousReading, 
      currentReading: double.tryParse(_readingController.text.trim()) ?? widget.room.currentReading,
      ratePerUnit: double.tryParse(_rateController.text.trim()) ?? widget.room.ratePerUnit,
      waterCharges: double.tryParse(_waterController.text.trim()) ?? 0.0,
      otherCharges: double.tryParse(_otherController.text.trim()) ?? 0.0,
      paymentStatus: widget.room.isOccupied ? widget.room.paymentStatus : 'Paid',
      isOccupied: true,
    );

    ref.read(rentalProvider.notifier).updateRoomTenant(updatedRoom);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Tenant details saved!')),
    );
    Navigator.pop(context);
  }

  void _checkout() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Checkout Tenant'),
        content: Text('Are you sure you want to checkout ${widget.room.tenantName}? This will reset room details to vacant.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              ref.read(rentalProvider.notifier).checkoutTenant(widget.room.roomNumber);
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Close details screen
            },
            child: const Text('Checkout', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _deleteRoom() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Room'),
        content: Text('Are you sure you want to delete Room ${widget.room.roomNumber}? This will permanently remove this room and all its billing records.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              ref.read(rentalProvider.notifier).deleteRoom(widget.room.roomNumber);
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Close details screen
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _generatePdfReceipt(String month) async {
    try {
      final file = await PdfService.generateRentalReceipt(widget.room, month);
      await OpenFilex.open(file.path);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('PDF Error: $e')));
    }
  }

  void _shareReceiptByWhatsApp(String month) async {
    try {
      final file = await PdfService.generateRentalReceipt(widget.room, month);
      
      final text = "*AVM APP - RENT RECEIPT*\n"
          "Room No: ${widget.room.roomNumber}\n"
          "Tenant: ${widget.room.tenantName}\n"
          "Month: $month\n"
          "Amount: ₹${widget.room.totalAmount.toStringAsFixed(2)}\n"
          "Status: ${widget.room.paymentStatus.toUpperCase()}\n"
          "Download receipt PDF attached.";

      await Share.shareXFiles([XFile(file.path)], text: text);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Share Error: $e')));
    }
  }

  void _shareTextReminderWhatsApp() async {
    final phone = widget.room.phone;
    final message = "Dear ${widget.room.tenantName},\n\n"
        "This is a friendly reminder that the rent and utilities for Room ${widget.room.roomNumber} is currently pending.\n"
        "Total Amount Due: ₹${widget.room.totalAmount.toStringAsFixed(2)}\n\n"
        "Kindly pay via GPAY/PhonePe/Paytm or cash. If already settled, please ignore. Thank you!";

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

    // Fallback to general share sheet if no phone number is saved
    Share.share(message);
  }

  void _printReceiptBluetooth(String month) async {
    final printer = BluetoothPrinterService.instance;
    if (printer.connectedDevice == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No Bluetooth printer connected. Go to settings to connect.')),
      );
      return;
    }

    final success = await printer.printReceipt(widget.room, month, false); // default to 58mm
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(success ? 'Receipt printing...' : 'Failed to print.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Read live room from provider state so the UI updates after billing
    final rentalState = ref.watch(rentalProvider);
    final liveRoom = rentalState.rooms.firstWhere(
      (r) => r.roomNumber == widget.room.roomNumber,
      orElse: () => widget.room, // fallback to constructor arg if not found
    );

    final isOccupied = liveRoom.isOccupied;
    final billingMonth = "${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}";

    return Scaffold(
      appBar: AppBar(
        title: Text('Room ${liveRoom.roomNumber} Details'),
        actions: [
          if (isOccupied)
            IconButton(
              icon: const Icon(Icons.no_accounts, color: Colors.white),
              tooltip: 'Checkout Tenant',
              onPressed: _checkout,
            ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
            tooltip: 'Delete Room',
            onPressed: _deleteRoom,
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Occupancy Header
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: isOccupied ? Colors.green.withOpacity(0.1) : Colors.grey.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(
                      isOccupied ? 'OCCUPIED BY: ${liveRoom.tenantName}' : 'ROOM STATUS: VACANT',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: isOccupied
                            ? Colors.green.shade700
                            : (isDark ? Colors.white60 : Colors.grey.shade700),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Tenant Information Section
                _buildSectionTitle('Tenant Profile Info'),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Tenant Name', prefixIcon: Icon(Icons.person)),
                  validator: (val) => val == null || val.trim().isEmpty ? 'Name is required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Phone Number (Optional)', prefixIcon: Icon(Icons.phone)),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _aadhaarController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Aadhaar Card Number', prefixIcon: Icon(Icons.credit_card)),
                  validator: (val) => val != null && val.isNotEmpty && val.length != 12 ? 'Enter a 12-digit Aadhaar' : null,
                ),
                const SizedBox(height: 20),

                // Financial Configuration Section
                _buildSectionTitle('Rent & Advance Details'),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _rentController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Rent Rate (INR)', prefixIcon: Icon(Icons.currency_rupee)),
                        validator: (val) => val == null || val.isEmpty ? 'Rent is required' : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _advanceController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Advance Deposit', prefixIcon: Icon(Icons.savings)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                
                // Dates selector row
                Row(
                  children: [
                    Expanded(
                      child: ListTile(
                        title: const Text('Move In Date', style: TextStyle(fontSize: 11)),
                        subtitle: Text(_moveInDate.toString().split(' ').first),
                        leading: const Icon(Icons.calendar_month, size: 20),
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _moveInDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2030),
                          );
                          if (picked != null) setState(() => _moveInDate = picked);
                        },
                      ),
                    ),
                    Expanded(
                      child: ListTile(
                        title: const Text('Lease Expiry Date', style: TextStyle(fontSize: 11)),
                        subtitle: Text(_expiryDate.toString().split(' ').first),
                        leading: const Icon(Icons.edit_calendar, size: 20),
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _expiryDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2030),
                          );
                          if (picked != null) setState(() => _expiryDate = picked);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Utilities Configuration Section
                _buildSectionTitle('Utilities & Readings'),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _meterController,
                        decoration: const InputDecoration(labelText: 'Meter Number'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _rateController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Rate / Unit (INR)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _readingController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Current Reading'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _waterController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Water Charges'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _otherController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Other Miscellaneous Charges'),
                ),
                const SizedBox(height: 32),

                // Primary Save / Update Button
                ElevatedButton(
                  onPressed: _onboardOrUpdateTenant,
                  child: Text(isOccupied ? 'Update Tenant Details' : 'Onboard Tenant'),
                ),
                const SizedBox(height: 16),

                // Occupied Quick Actions
                if (isOccupied) ...[
                  const Divider(),
                  _buildSectionTitle('Tenant Billing Actions'),
                  
                  // Bill Status display
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: liveRoom.paymentStatus == 'Paid' ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Total Due: ₹${liveRoom.totalAmount.toStringAsFixed(2)}',
                          style: TextStyle(fontWeight: FontWeight.bold, color: liveRoom.paymentStatus == 'Paid' ? Colors.green.shade700 : Colors.red.shade700),
                        ),
                        Text(
                          liveRoom.paymentStatus.toUpperCase(),
                          style: TextStyle(fontWeight: FontWeight.bold, color: liveRoom.paymentStatus == 'Paid' ? Colors.green.shade700 : Colors.red.shade700),
                        ),
                      ],
                    ),
                  ),

                  // Actions grid
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => BillingScreen(room: liveRoom),
                              ),
                            );
                          },
                          icon: const Icon(Icons.electric_meter),
                          label: const Text('Utility Bill'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: liveRoom.paymentStatus == 'Pending' ? () {
                            // Record payment confirmation
                            final billingHistoryRecord = ref.read(rentalProvider).billingHistory.firstWhere((h) => h.roomNumber == liveRoom.roomNumber && h.paymentStatus == 'Pending');
                            ref.read(rentalProvider.notifier).recordPayment(
                              liveRoom.roomNumber,
                              billingHistoryRecord.id!,
                              DateTime.now().toLocal().toString().split(' ').first,
                            );
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Payment recorded!')));
                          } : null,
                          icon: const Icon(Icons.payments),
                          label: const Text('Record Pay'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  
                  // Export & share options
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _generatePdfReceipt(billingMonth),
                          icon: const Icon(Icons.picture_as_pdf),
                          label: const Text('PDF'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _shareReceiptByWhatsApp(billingMonth),
                          icon: const Icon(Icons.share),
                          label: const Text('Share WhatsApp'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (liveRoom.paymentStatus == 'Pending') ...[
                    OutlinedButton.icon(
                      onPressed: _shareTextReminderWhatsApp,
                      icon: const Icon(Icons.message_outlined),
                      label: const Text('Send Rent/Bill Text Reminder (WhatsApp)'),
                    ),
                    const SizedBox(height: 8),
                  ],
                  
                  // Print button
                  OutlinedButton.icon(
                    onPressed: () => _printReceiptBluetooth(billingMonth),
                    icon: const Icon(Icons.print),
                    label: const Text('Print via Thermal Printer (BLE)'),
                  ),
                  const SizedBox(height: 24),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0, top: 4.0),
      child: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 15,
          color: isDark ? Colors.cyan.shade200 : Colors.blueGrey.shade700,
        ),
      ),
    );
  }
}
