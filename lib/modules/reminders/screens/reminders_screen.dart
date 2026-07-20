import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:avm_app/modules/reminders/models/reminder.dart';
import 'package:avm_app/modules/reminders/providers/reminder_provider.dart';
import 'package:avm_app/core/services/notification_service.dart';

class RemindersScreen extends ConsumerStatefulWidget {
  const RemindersScreen({super.key});

  @override
  ConsumerState<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends ConsumerState<RemindersScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  
  String _selectedCategory = 'Salary';
  DateTime _dueDate = DateTime.now();
  int _leadDays = 0; // 0 = On due date, 1, 3, 7 days before
  String _repeatInterval = 'None';

  final List<String> _categories = [
    'Salary', 'SIP', 'Insurance', 'FD', 'Rent', 'Electricity', 'Water', 
    'Property Tax', 'Bus Pass', 'Vehicle Insurance', 'DL', 'Passport', 
    'Aadhaar', 'PAN', 'Client Follow-up', 'Birthday', 'Anniversary', 'Meeting', 'Other'
  ];

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  void _showAddReminderSheet() {
    _titleController.clear();
    _selectedCategory = 'Salary';
    _dueDate = DateTime.now();
    _leadDays = 0;
    _repeatInterval = 'None';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 16,
                right: 16,
                top: 16,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Schedule Reminder', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                      ],
                    ),
                    const Divider(),
                    TextFormField(
                      controller: _titleController,
                      decoration: const InputDecoration(labelText: 'Reminder Title *'),
                      validator: (val) => val == null || val.trim().isEmpty ? 'Title is required' : null,
                    ),
                    const SizedBox(height: 12),
                    
                    // Category selector
                    DropdownButtonFormField<String>(
                      value: _selectedCategory,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                      onChanged: (val) => setModalState(() => _selectedCategory = val ?? 'Other'),
                    ),
                    const SizedBox(height: 12),
                    
                    // Date selection
                    ListTile(
                      title: Text('Due Date: ${_dueDate.toString().split(' ').first}'),
                      leading: const Icon(Icons.calendar_today),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _dueDate,
                          firstDate: DateTime.now(),
                          lastDate: DateTime(2030),
                        );
                        if (picked != null) setModalState(() => _dueDate = picked);
                      },
                    ),
                    const SizedBox(height: 12),
                    
                    // Lead Days Selector
                    DropdownButtonFormField<int>(
                      value: _leadDays,
                      decoration: const InputDecoration(labelText: 'Notification Offset'),
                      items: const [
                        DropdownMenuItem(value: 0, child: Text('On Due Date')),
                        DropdownMenuItem(value: 1, child: Text('1 Day Before')),
                        DropdownMenuItem(value: 3, child: Text('3 Days Before')),
                        DropdownMenuItem(value: 7, child: Text('7 Days Before')),
                      ],
                      onChanged: (val) => setModalState(() => _leadDays = val ?? 0),
                    ),
                    const SizedBox(height: 12),

                    // Repeat Option
                    DropdownButtonFormField<String>(
                      value: _repeatInterval,
                      decoration: const InputDecoration(labelText: 'Repeat Cycle'),
                      items: const [
                        DropdownMenuItem(value: 'None', child: Text('Once (No Repeat)')),
                        DropdownMenuItem(value: 'Daily', child: Text('Every Day')),
                        DropdownMenuItem(value: 'Weekly', child: Text('Every Week')),
                        DropdownMenuItem(value: 'Monthly', child: Text('Every Month')),
                        DropdownMenuItem(value: 'Yearly', child: Text('Every Year')),
                      ],
                      onChanged: (val) => setModalState(() => _repeatInterval = val ?? 'None'),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: () => _saveReminder(context),
                      child: const Text('Post Reminder'),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _saveReminder(BuildContext modalContext) {
    if (!_formKey.currentState!.validate()) return;

    final rem = Reminder(
      title: _titleController.text.trim(),
      category: _selectedCategory,
      dueDate: _dueDate,
      intervalBefore: _leadDays,
      repeatInterval: _repeatInterval,
    );

    ref.read(reminderProvider.notifier).addReminder(rem);
    
    // Offline local notification schedule calculation
    final notificationTime = _dueDate.subtract(Duration(days: _leadDays));
    NotificationService.instance.scheduleNotification(
      id: DateTime.now().millisecondsSinceEpoch.hashCode,
      title: 'AVM Alert: ${rem.category}',
      body: '${rem.title} is due on ${rem.dueDate.toString().split(' ').first}',
      scheduledDate: notificationTime,
    );

    Navigator.pop(modalContext);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Reminder set!')));
  }

  @override
  Widget build(BuildContext context) {
    final reminderState = ref.watch(reminderProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('REMINDERS & ALERTS'),
      ),
      body: reminderState.isLoading
          ? const Center(child: CircularProgressIndicator())
          : reminderState.reminders.isEmpty
              ? const Center(child: Text('No reminders set. Add reminders below.'))
              : ListView.builder(
                  itemCount: reminderState.reminders.length,
                  itemBuilder: (context, index) {
                    final r = reminderState.reminders[index];
                    final dueDays = r.dueDate.difference(DateTime.now()).inDays;
                    
                    return Dismissible(
                      key: Key(r.id.toString()),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        color: Colors.red,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: const Icon(Icons.delete, color: Colors.white),
                      ),
                      onDismissed: (_) {
                        if (r.id != null) {
                          ref.read(reminderProvider.notifier).deleteReminder(r.id!);
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Reminder deleted')));
                        }
                      },
                      child: Card(
                        child: ListTile(
                          leading: IconButton(
                            icon: Icon(
                              r.isCompleted ? Icons.check_circle : Icons.radio_button_unchecked,
                              color: r.isCompleted ? Colors.green : Colors.grey,
                            ),
                            onPressed: () {
                              ref.read(reminderProvider.notifier).toggleReminderCompletion(r);
                            },
                          ),
                          title: Text(
                            r.title,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              decoration: r.isCompleted ? TextDecoration.lineThrough : null,
                            ),
                          ),
                          subtitle: Text(
                            'Due: ${r.dueDate.toString().split(' ').first} (${r.category})'
                            '${r.intervalBefore > 0 ? " • Notify ${r.intervalBefore}d before" : ""}'
                            '${r.repeatInterval != "None" ? " • Repeat ${r.repeatInterval}" : ""}',
                            style: const TextStyle(fontSize: 11),
                          ),
                          trailing: Builder(builder: (context) {
                            final chipDark = theme.brightness == Brightness.dark;
                            Color chipBg;
                            Color chipText;
                            if (dueDays <= 0) {
                              chipBg = Colors.red;
                              chipText = Colors.white;
                            } else if (dueDays <= 3) {
                              chipBg = Colors.orange.shade400;
                              chipText = Colors.white;
                            } else {
                              chipBg = chipDark ? Colors.grey.shade700 : Colors.green.shade100;
                              chipText = chipDark ? Colors.white : Colors.green.shade800;
                            }
                            return Chip(
                              label: Text(
                                dueDays == 0
                                    ? 'Today'
                                    : (dueDays < 0 ? 'Overdue' : '$dueDays days left'),
                                style: TextStyle(color: chipText, fontSize: 9),
                              ),
                              backgroundColor: chipBg,
                            );
                          }),
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddReminderSheet,
        child: const Icon(Icons.add_alarm),
      ),
    );
  }
}
