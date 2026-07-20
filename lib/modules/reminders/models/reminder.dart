class Reminder {
  final int? id;
  final String title;
  final String category; // 'Salary', 'SIP', 'Insurance', 'FD', 'Rent', etc.
  final DateTime dueDate;
  final int intervalBefore; // 0 (on due date), 1, 3, 7 days before
  final bool isCompleted;
  final String repeatInterval; // 'None', 'Daily', 'Weekly', 'Monthly', 'Yearly'

  Reminder({
    this.id,
    required this.title,
    required this.category,
    required this.dueDate,
    this.intervalBefore = 0,
    this.isCompleted = false,
    this.repeatInterval = 'None',
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'category': category,
      'due_date': dueDate.toIso8601String(),
      'interval_before': intervalBefore,
      'is_completed': isCompleted ? 1 : 0,
      'repeat_interval': repeatInterval,
    };
  }

  factory Reminder.fromMap(Map<String, dynamic> map) {
    return Reminder(
      id: map['id'] as int?,
      title: map['title'] as String,
      category: map['category'] as String,
      dueDate: DateTime.parse(map['due_date'] as String),
      intervalBefore: map['interval_before'] as int? ?? 0,
      isCompleted: (map['is_completed'] as int? ?? 0) == 1,
      repeatInterval: map['repeat_interval'] as String? ?? 'None',
    );
  }
}
