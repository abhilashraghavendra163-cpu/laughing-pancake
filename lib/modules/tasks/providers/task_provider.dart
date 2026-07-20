import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:avm_app/core/database/db_helper.dart';
import 'package:avm_app/modules/tasks/models/task_item.dart';

class TaskState {
  final List<TaskItem> tasks;
  final bool isLoading;

  TaskState({
    this.tasks = const [],
    this.isLoading = false,
  });

  TaskState copyWith({
    List<TaskItem>? tasks,
    bool? isLoading,
  }) {
    return TaskState(
      tasks: tasks ?? this.tasks,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class TaskNotifier extends StateNotifier<TaskState> {
  final _dbHelper = DatabaseHelper.instance;

  TaskNotifier() : super(TaskState()) {
    refresh();
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true);
    final db = await _dbHelper.database;

    final List<Map<String, dynamic>> maps = await db.query(
      'tasks',
      orderBy: 'is_completed ASC, due_date ASC, priority DESC',
    );
    final tasks = maps.map((m) => TaskItem.fromMap(m)).toList();

    state = TaskState(
      tasks: tasks,
      isLoading: false,
    );
  }

  Future<void> addTask(TaskItem task) async {
    final db = await _dbHelper.database;
    await db.insert('tasks', task.toMap());
    await refresh();
  }

  Future<void> updateTask(TaskItem task) async {
    if (task.id == null) return;
    final db = await _dbHelper.database;
    await db.update(
      'tasks',
      task.toMap(),
      where: 'id = ?',
      whereArgs: [task.id],
    );
    await refresh();
  }

  Future<void> toggleTaskCompletion(TaskItem task) async {
    if (task.id == null) return;
    final db = await _dbHelper.database;
    
    // Toggle completion status
    final completed = !task.isCompleted;
    
    // If it's a repeating task and we're marking it complete, we should roll over its due date instead of just closing it!
    // Or we close it and automatically spawn the next occurrence!
    // Let's implement rollover for recurrence if completed:
    DateTime nextDueDate = task.dueDate;
    bool shouldRollover = false;
    
    if (completed && task.repeatInterval != 'None') {
      shouldRollover = true;
      if (task.repeatInterval == 'Daily') {
        nextDueDate = task.dueDate.add(const Duration(days: 1));
      } else if (task.repeatInterval == 'Weekly') {
        nextDueDate = task.dueDate.add(const Duration(days: 7));
      } else if (task.repeatInterval == 'Monthly') {
        // Simple add 30 days or correct month calculation
        nextDueDate = DateTime(task.dueDate.year, task.dueDate.month + 1, task.dueDate.day);
      }
    }

    if (shouldRollover) {
      // Create next instance or update current with new due date (uncompleted)
      await db.update(
        'tasks',
        {
          'due_date': nextDueDate.toIso8601String(),
          'is_completed': 0, // resets completion for next occurrence
        },
        where: 'id = ?',
        whereArgs: [task.id],
      );
    } else {
      await db.update(
        'tasks',
        {
          'is_completed': completed ? 1 : 0,
        },
        where: 'id = ?',
        whereArgs: [task.id],
      );
    }
    
    await refresh();
  }

  Future<void> deleteTask(int id) async {
    final db = await _dbHelper.database;
    await db.delete(
      'tasks',
      where: 'id = ?',
      whereArgs: [id],
    );
    await refresh();
  }
}

final taskProvider = StateNotifierProvider<TaskNotifier, TaskState>((ref) {
  return TaskNotifier();
});
