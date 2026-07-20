class BusinessAccount {
  final int? id;
  final String name;
  final String type; // 'Asset', 'Liability', 'Equity', 'Revenue', 'Expense'
  final String code;
  final String? description;
  final double balance;

  BusinessAccount({
    this.id,
    required this.name,
    required this.type,
    required this.code,
    this.description,
    this.balance = 0.0,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'type': type,
      'code': code,
      'description': description,
      'balance': balance,
    };
  }

  factory BusinessAccount.fromMap(Map<String, dynamic> map) {
    return BusinessAccount(
      id: map['id'] as int?,
      name: map['name'] as String,
      type: map['type'] as String,
      code: map['code'] as String,
      description: map['description'] as String?,
      balance: (map['balance'] as num? ?? 0.0).toDouble(),
    );
  }
}
