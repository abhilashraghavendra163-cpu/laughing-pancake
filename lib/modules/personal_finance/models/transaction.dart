class PersonalTransaction {
  final int? id;
  final double amount;
  final String type; // 'income' or 'expense'
  final String category;
  final DateTime date;
  final String? notes;
  final String account; // 'Cash', 'Bank', 'UPI'

  PersonalTransaction({
    this.id,
    required this.amount,
    required this.type,
    required this.category,
    required this.date,
    this.notes,
    required this.account,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'amount': amount,
      'type': type,
      'category': category,
      'date': date.toIso8601String(),
      'notes': notes,
      'account': account,
    };
  }

  factory PersonalTransaction.fromMap(Map<String, dynamic> map) {
    return PersonalTransaction(
      id: map['id'] as int?,
      amount: (map['amount'] as num).toDouble(),
      type: map['type'] as String,
      category: map['category'] as String,
      date: DateTime.parse(map['date'] as String),
      notes: map['notes'] as String?,
      account: map['account'] as String,
    );
  }
}
