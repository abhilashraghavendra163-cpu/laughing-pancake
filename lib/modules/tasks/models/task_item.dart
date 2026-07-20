class TaskItem {
  final int? id;
  final String title;
  final String? notes;
  final String priority; // 'High', 'Medium', 'Low'
  final DateTime dueDate;
  final bool isCompleted;
  final String repeatInterval; // 'None', 'Daily', 'Weekly', 'Monthly'
  final String? photoPath; // Local path to attached image

  TaskItem({
    this.id,
    required this.title,
    this.notes,
    this.priority = 'Medium',
    required this.dueDate,
    this.isCompleted = false,
    this.repeatInterval = 'None',
    this.photoPath,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'notes': notes,
      'priority': priority,
      'due_date': dueDate.toIso8601String(),
      'is_completed': isCompleted ? 1 : 0,
      'repeat_interval': repeatInterval,
      'photo_path': photoPath,
    };
  }

  factory TaskItem.fromMap(Map<String, dynamic> map) {
    return TaskItem(
      id: map['id'] as int?,
      title: map['title'] as String,
      notes: map['notes'] as String?,
      priority: map['priority'] as String? ?? 'Medium',
      dueDate: DateTime.parse(map['due_date'] as String),
      isCompleted: (map['is_completed'] as int? ?? 0) == 1,
      repeatInterval: map['repeat_interval'] as String? ?? 'None',
      photoPath: map['photo_path'] as String?,
    );
  }
}
