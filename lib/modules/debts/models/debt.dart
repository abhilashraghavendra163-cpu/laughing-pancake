class Debt {
  final int? id;
  final String friendName;
  final String? phone;
  final double amount;
  final String type; // 'Lent' or 'Borrowed'
  final DateTime date;
  final String? notes;
  final DateTime? dueDate;
  final bool isSettled;

  Debt({
    this.id,
    required this.friendName,
    this.phone,
    required this.amount,
    required this.type,
    required this.date,
    this.notes,
    this.dueDate,
    this.isSettled = false,
  });

  factory Debt.fromMap(Map<String, dynamic> map) {
    return Debt(
      id: map['id'] as int?,
      friendName: map['friend_name'] as String,
      phone: map['phone'] as String?,
      amount: map['amount'] as double,
      type: map['type'] as String,
      date: DateTime.parse(map['date'] as String),
      notes: map['notes'] as String?,
      dueDate: map['due_date'] != null && (map['due_date'] as String).isNotEmpty
          ? DateTime.parse(map['due_date'] as String)
          : null,
      isSettled: (map['is_settled'] as int) == 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'friend_name': friendName,
      'phone': phone,
      'amount': amount,
      'type': type,
      'date': date.toIso8601String(),
      'notes': notes,
      'due_date': dueDate?.toIso8601String(),
      'is_settled': isSettled ? 1 : 0,
    };
  }

  Debt copyWith({
    int? id,
    String? friendName,
    String? phone,
    double? amount,
    String? type,
    DateTime? date,
    String? notes,
    DateTime? dueDate,
    bool? isSettled,
  }) {
    return Debt(
      id: id ?? this.id,
      friendName: friendName ?? this.friendName,
      phone: phone ?? this.phone,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      date: date ?? this.date,
      notes: notes ?? this.notes,
      dueDate: dueDate ?? this.dueDate,
      isSettled: isSettled ?? this.isSettled,
    );
  }
}
