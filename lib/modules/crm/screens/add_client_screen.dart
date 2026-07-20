import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:avm_app/modules/crm/models/client.dart';
import 'package:avm_app/modules/crm/providers/crm_provider.dart';

class AddClientScreen extends ConsumerStatefulWidget {
  final Client? client; // If non-null, we are in Edit Mode

  const AddClientScreen({super.key, this.client});

  @override
  ConsumerState<AddClientScreen> createState() => _AddClientScreenState();
}

class _AddClientScreenState extends ConsumerState<AddClientScreen> {
  final _formKey = GlobalKey<FormState>();
  
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _emailController;
  late TextEditingController _addressController;
  late TextEditingController _serviceController;
  late TextEditingController _sipController;
  late TextEditingController _insController;
  late TextEditingController _fdController;
  late TextEditingController _meetingController;
  late TextEditingController _customNotesController;

  DateTime? _followUpDate;

  @override
  void initState() {
    super.initState();
    final c = widget.client;
    _nameController = TextEditingController(text: c?.name ?? '');
    _phoneController = TextEditingController(text: c?.phone ?? '');
    _emailController = TextEditingController(text: c?.email ?? '');
    _addressController = TextEditingController(text: c?.address ?? '');
    _serviceController = TextEditingController(text: c?.serviceTaken ?? '');
    _sipController = TextEditingController(text: c?.sipDetails ?? '');
    _insController = TextEditingController(text: c?.insuranceDetails ?? '');
    _fdController = TextEditingController(text: c?.fdDetails ?? '');
    _meetingController = TextEditingController(text: c?.meetingNotes ?? '');
    _customNotesController = TextEditingController(text: c?.customNotes ?? '');
    _followUpDate = c?.followUpDate;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _serviceController.dispose();
    _sipController.dispose();
    _insController.dispose();
    _fdController.dispose();
    _meetingController.dispose();
    _customNotesController.dispose();
    super.dispose();
  }

  void _saveClient() {
    if (!_formKey.currentState!.validate()) return;

    final client = Client(
      id: widget.client?.id,
      name: _nameController.text.trim(),
      phone: _phoneController.text.trim().isEmpty ? null : _phoneController.text.trim(),
      email: _emailController.text.trim().isEmpty ? null : _emailController.text.trim(),
      address: _addressController.text.trim().isEmpty ? null : _addressController.text.trim(),
      serviceTaken: _serviceController.text.trim().isEmpty ? null : _serviceController.text.trim(),
      sipDetails: _sipController.text.trim().isEmpty ? null : _sipController.text.trim(),
      insuranceDetails: _insController.text.trim().isEmpty ? null : _insController.text.trim(),
      fdDetails: _fdController.text.trim().isEmpty ? null : _fdController.text.trim(),
      meetingNotes: _meetingController.text.trim().isEmpty ? null : _meetingController.text.trim(),
      followUpDate: _followUpDate,
      customNotes: _customNotesController.text.trim().isEmpty ? null : _customNotesController.text.trim(),
    );

    if (widget.client != null) {
      ref.read(crmProvider.notifier).updateClient(client);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Client details updated!')));
    } else {
      ref.read(crmProvider.notifier).addClient(client);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Client added successfully!')));
    }

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEdit = widget.client != null;
    final isDark = theme.brightness == Brightness.dark;
    final labelColor = isDark ? Colors.cyan.shade200 : Colors.blueGrey.shade700;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Client Profile' : 'New Client Registration'),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeading('Contact Details', labelColor),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Client Full Name *', prefixIcon: Icon(Icons.person)),
                  validator: (val) => val == null || val.trim().isEmpty ? 'Name is required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Phone Number', prefixIcon: Icon(Icons.phone)),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email Address', prefixIcon: Icon(Icons.email)),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _addressController,
                  decoration: const InputDecoration(labelText: 'Address', prefixIcon: Icon(Icons.location_on)),
                ),
                const SizedBox(height: 20),

                _buildHeading('Services & Holdings', labelColor),
                TextFormField(
                  controller: _serviceController,
                  decoration: const InputDecoration(labelText: 'Service Taken / Description', prefixIcon: Icon(Icons.handshake)),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _sipController,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'SIP Details (Mutual Funds)', prefixIcon: Icon(Icons.trending_up)),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _insController,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Insurance Details (Life/Health)', prefixIcon: Icon(Icons.shield)),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _fdController,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Fixed Deposit (FD) Details', prefixIcon: Icon(Icons.savings)),
                ),
                const SizedBox(height: 20),

                _buildHeading('Meetings & Schedules', labelColor),
                TextFormField(
                  controller: _meetingController,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Meeting Notes', prefixIcon: Icon(Icons.edit_note)),
                ),
                const SizedBox(height: 12),
                
                // Follow up Date picker
                ListTile(
                  title: Text(_followUpDate == null
                      ? 'Select Follow-up Date'
                      : 'Follow-up: ${_followUpDate!.toLocal().toString().split(' ').first}'),
                  leading: const Icon(Icons.alarm),
                  trailing: const Icon(Icons.calendar_today),
                  tileColor: theme.cardTheme.color,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _followUpDate ?? DateTime.now().add(const Duration(days: 7)),
                      firstDate: DateTime.now(),
                      lastDate: DateTime(2030),
                    );
                    if (picked != null) {
                      setState(() {
                        _followUpDate = picked;
                      });
                    }
                  },
                ),
                const SizedBox(height: 20),

                // Blank/Custom Notes Section
                _buildHeading('Custom Notes / Blank Section', labelColor),
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: isDark ? Colors.cyan.shade900 : Colors.blue.shade100, width: 1.5),
                  ),
                  child: TextFormField(
                    controller: _customNotesController,
                    maxLines: 8,
                    keyboardType: TextInputType.multiline,
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Blank Notes (Enter anything manually)',
                      hintText: 'e.g., custom details, extra info, anything you want to record for this client...',
                      prefixIcon: const Icon(Icons.notes),
                      alignLabelWithHint: true,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.all(16),
                    ),
                  ),
                ),
                const SizedBox(height: 32),

                ElevatedButton(
                  onPressed: _saveClient,
                  child: Text(isEdit ? 'Update Client' : 'Register Client'),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeading(String text, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0, top: 4.0),
      child: Text(
        text,
        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: color),
      ),
    );
  }
}
