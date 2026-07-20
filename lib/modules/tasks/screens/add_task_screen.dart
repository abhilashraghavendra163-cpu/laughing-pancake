import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:avm_app/modules/tasks/models/task_item.dart';
import 'package:avm_app/modules/tasks/providers/task_provider.dart';

class AddTaskScreen extends ConsumerStatefulWidget {
  const AddTaskScreen({super.key});

  @override
  ConsumerState<AddTaskScreen> createState() => _AddTaskScreenState();
}

class _AddTaskScreenState extends ConsumerState<AddTaskScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _notesController = TextEditingController();

  String _priority = 'Medium'; // 'High', 'Medium', 'Low'
  String _repeatInterval = 'None'; // 'None', 'Daily', 'Weekly', 'Monthly'
  DateTime _dueDate = DateTime.now();
  String? _photoPath;

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _pickPhoto() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.image);
    if (result != null && result.files.single.path != null) {
      setState(() {
        _photoPath = result.files.single.path;
      });
    }
  }

  void _saveTask() {
    if (!_formKey.currentState!.validate()) return;

    final task = TaskItem(
      title: _titleController.text.trim(),
      notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
      priority: _priority,
      dueDate: _dueDate,
      repeatInterval: _repeatInterval,
      photoPath: _photoPath,
    );

    ref.read(taskProvider.notifier).addTask(task);
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Task scheduled successfully!')),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Task'),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Title Field
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: 'Task Title *',
                    prefixIcon: Icon(Icons.task),
                  ),
                  validator: (val) => val == null || val.trim().isEmpty ? 'Title is required' : null,
                ),
                const SizedBox(height: 16),

                // Notes Field
                TextFormField(
                  controller: _notesController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Notes & Description',
                    prefixIcon: Icon(Icons.note),
                  ),
                ),
                const SizedBox(height: 16),

                // Priority Selection
                DropdownButtonFormField<String>(
                  value: _priority,
                  decoration: const InputDecoration(
                    labelText: 'Task Priority',
                    prefixIcon: Icon(Icons.priority_high),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'High', child: Text('High Priority')),
                    DropdownMenuItem(value: 'Medium', child: Text('Medium Priority')),
                    DropdownMenuItem(value: 'Low', child: Text('Low Priority')),
                  ],
                  onChanged: (val) {
                    setState(() {
                      _priority = val ?? 'Medium';
                    });
                  },
                ),
                const SizedBox(height: 16),

                // Repeat Selection
                DropdownButtonFormField<String>(
                  value: _repeatInterval,
                  decoration: const InputDecoration(
                    labelText: 'Repeat Interval',
                    prefixIcon: Icon(Icons.sync),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'None', child: Text('Does Not Repeat')),
                    DropdownMenuItem(value: 'Daily', child: Text('Repeat Daily')),
                    DropdownMenuItem(value: 'Weekly', child: Text('Repeat Weekly')),
                    DropdownMenuItem(value: 'Monthly', child: Text('Repeat Monthly')),
                  ],
                  onChanged: (val) {
                    setState(() {
                      _repeatInterval = val ?? 'None';
                    });
                  },
                ),
                const SizedBox(height: 16),

                // Date Picker Tile
                ListTile(
                  title: Text('Due Date: ${_dueDate.toString().split(' ').first}'),
                  leading: const Icon(Icons.calendar_today),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  tileColor: theme.cardTheme.color,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  onTap: () async {
                    final pickedDate = await showDatePicker(
                      context: context,
                      initialDate: _dueDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (pickedDate != null) {
                      setState(() {
                        _dueDate = pickedDate;
                      });
                    }
                  },
                ),
                const SizedBox(height: 16),

                // File Attachment Area
                ListTile(
                  title: Text(_photoPath == null ? 'Attach Image / Receipt' : 'Photo Attached!'),
                  subtitle: _photoPath != null ? Text(_photoPath!.split('\\').last, style: const TextStyle(fontSize: 10)) : null,
                  leading: const Icon(Icons.camera_alt),
                  trailing: _photoPath == null
                      ? const Icon(Icons.add)
                      : IconButton(
                          icon: const Icon(Icons.clear, color: Colors.red),
                          onPressed: () {
                            setState(() {
                              _photoPath = null;
                            });
                          },
                        ),
                  tileColor: theme.cardTheme.color,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  onTap: _photoPath == null ? _pickPhoto : null,
                ),
                const SizedBox(height: 32),

                // Save button
                ElevatedButton(
                  onPressed: _saveTask,
                  child: const Text('Save Task'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
