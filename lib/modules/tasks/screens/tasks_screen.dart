import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:avm_app/modules/tasks/models/task_item.dart';
import 'package:avm_app/modules/tasks/providers/task_provider.dart';
import 'package:avm_app/modules/tasks/screens/add_task_screen.dart';

class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  @override
  Widget build(BuildContext context) {
    final taskState = ref.watch(taskProvider);
    final theme = Theme.of(context);

    final pendingTasks = taskState.tasks.where((t) => !t.isCompleted).toList();
    final completedTasks = taskState.tasks.where((t) => t.isCompleted).toList();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('TASK MANAGER'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Pending'),
              Tab(text: 'Completed'),
            ],
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,
          ),
        ),
        body: taskState.isLoading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  _buildTaskList(pendingTasks, theme),
                  _buildTaskList(completedTasks, theme),
                ],
              ),
        floatingActionButton: FloatingActionButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const AddTaskScreen()),
            );
          },
          child: const Icon(Icons.add_task),
        ),
      ),
    );
  }

  Widget _buildTaskList(List<TaskItem> tasks, ThemeData theme) {
    if (tasks.isEmpty) {
      return const Center(child: Text('No tasks in this list.', style: TextStyle(color: Colors.grey)));
    }

    return ListView.builder(
      itemCount: tasks.length,
      itemBuilder: (context, index) {
        final task = tasks[index];
        final dueDays = task.dueDate.difference(DateTime.now()).inDays;
        
        Color priorityColor;
        switch (task.priority) {
          case 'High':
            priorityColor = Colors.red;
            break;
          case 'Low':
            priorityColor = Colors.green;
            break;
          default:
            priorityColor = Colors.orange;
        }

        return Dismissible(
          key: Key(task.id.toString()),
          direction: DismissDirection.endToStart,
          background: Container(
            color: Colors.red,
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: const Icon(Icons.delete, color: Colors.white),
          ),
          onDismissed: (_) {
            if (task.id != null) {
              ref.read(taskProvider.notifier).deleteTask(task.id!);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Task deleted')));
            }
          },
          child: Card(
            child: ListTile(
              leading: Checkbox(
                value: task.isCompleted,
                onChanged: (_) {
                  ref.read(taskProvider.notifier).toggleTaskCompletion(task);
                },
              ),
              title: Text(
                task.title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                ),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (task.notes != null && task.notes!.isNotEmpty) Text(task.notes!, style: const TextStyle(fontSize: 12)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.calendar_today, size: 12, color: Colors.grey.shade600),
                      const SizedBox(width: 4),
                      Text(
                        'Due: ${task.dueDate.toString().split(' ').first}',
                        style: TextStyle(
                          fontSize: 10,
                          color: dueDays < 0 && !task.isCompleted ? Colors.red : Colors.grey.shade600,
                          fontWeight: dueDays < 0 && !task.isCompleted ? FontWeight.bold : null,
                        ),
                      ),
                      if (task.repeatInterval != 'None') ...[
                        const SizedBox(width: 8),
                        const Icon(Icons.sync, size: 12, color: Colors.blue),
                        const SizedBox(width: 4),
                        Text(task.repeatInterval, style: const TextStyle(fontSize: 10, color: Colors.blue)),
                      ],
                    ],
                  ),
                ],
              ),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: priorityColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: priorityColor.withOpacity(0.4)),
                    ),
                    child: Text(
                      task.priority,
                      style: TextStyle(color: priorityColor, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
                  if (task.photoPath != null) ...[
                    const SizedBox(height: 4),
                    const Icon(Icons.attachment, size: 14, color: Colors.grey),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
