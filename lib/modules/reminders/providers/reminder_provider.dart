import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:avm_app/core/database/db_helper.dart';
import 'package:avm_app/modules/reminders/models/reminder.dart';

class ReminderState {
  final List<Reminder> reminders;
  final bool isLoading;

  ReminderState({
    this.reminders = const [],
    this.isLoading = false,
  });

  ReminderState copyWith({
    List<Reminder>? reminders,
    bool? isLoading,
  }) {
    return ReminderState(
      reminders: reminders ?? this.reminders,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class ReminderNotifier extends StateNotifier<ReminderState> {
  final _dbHelper = DatabaseHelper.instance;

  ReminderNotifier() : super(ReminderState()) {
    refresh();
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true);
    final db = await _dbHelper.database;

    final List<Map<String, dynamic>> maps = await db.query(
      'reminders',
      orderBy: 'is_completed ASC, due_date ASC',
    );
    final reminders = maps.map((m) => Reminder.fromMap(m)).toList();

    state = ReminderState(
      reminders: reminders,
      isLoading: false,
    );
  }

  Future<void> addReminder(Reminder reminder) async {
    final db = await _dbHelper.database;
    await db.insert('reminders', reminder.toMap());
    await refresh();
  }

  Future<void> updateReminder(Reminder reminder) async {
    if (reminder.id == null) return;
    final db = await _dbHelper.database;
    await db.update(
      'reminders',
      reminder.toMap(),
      where: 'id = ?',
      whereArgs: [reminder.id],
    );
    await refresh();
  }

  Future<void> toggleReminderCompletion(Reminder reminder) async {
    if (reminder.id == null) return;
    final db = await _dbHelper.database;
    
    final completed = !reminder.isCompleted;
    DateTime nextDueDate = reminder.dueDate;
    bool shouldRollover = false;

    if (completed && reminder.repeatInterval != 'None') {
      shouldRollover = true;
      if (reminder.repeatInterval == 'Daily') {
        nextDueDate = reminder.dueDate.add(const Duration(days: 1));
      } else if (reminder.repeatInterval == 'Weekly') {
        nextDueDate = reminder.dueDate.add(const Duration(days: 7));
      } else if (reminder.repeatInterval == 'Monthly') {
        nextDueDate = DateTime(reminder.dueDate.year, reminder.dueDate.month + 1, reminder.dueDate.day);
      } else if (reminder.repeatInterval == 'Yearly') {
        nextDueDate = DateTime(reminder.dueDate.year + 1, reminder.dueDate.month, reminder.dueDate.day);
      }
    }

    if (shouldRollover) {
      await db.update(
        'reminders',
        {
          'due_date': nextDueDate.toIso8601String(),
          'is_completed': 0,
        },
        where: 'id = ?',
        whereArgs: [reminder.id],
      );
    } else {
      await db.update(
        'reminders',
        {
          'is_completed': completed ? 1 : 0,
        },
        where: 'id = ?',
        whereArgs: [reminder.id],
      );
    }
    await refresh();
  }

  Future<void> deleteReminder(int id) async {
    final db = await _dbHelper.database;
    await db.delete(
      'reminders',
      where: 'id = ?',
      whereArgs: [id],
    );
    await refresh();
  }
}

final reminderProvider = StateNotifierProvider<ReminderNotifier, ReminderState>((ref) {
  return ReminderNotifier();
});
