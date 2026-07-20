class BusinessJournal {
  final int? id;
  final DateTime date;
  final String voucherType; // 'Receipt', 'Payment', 'Journal'
  final String voucherNumber;
  final String? description;
  final List<BusinessJournalLine> lines;

  BusinessJournal({
    this.id,
    required this.date,
    required this.voucherType,
    required this.voucherNumber,
    this.description,
    this.lines = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'date': date.toIso8601String(),
      'voucher_type': voucherType,
      'voucher_number': voucherNumber,
      'description': description,
    };
  }

  factory BusinessJournal.fromMap(Map<String, dynamic> map, {List<BusinessJournalLine> lines = const []}) {
    return BusinessJournal(
      id: map['id'] as int?,
      date: DateTime.parse(map['date'] as String),
      voucherType: map['voucher_type'] as String,
      voucherNumber: map['voucher_number'] as String,
      description: map['description'] as String?,
      lines: lines,
    );
  }
}

class BusinessJournalLine {
  final int? id;
  final int? journalId;
  final int accountId;
  final String? accountName; // Optional helper for UI display
  final double debit;
  final double credit;

  BusinessJournalLine({
    this.id,
    this.journalId,
    required this.accountId,
    this.accountName,
    required this.debit,
    required this.credit,
  });

  Map<String, dynamic> toMap(int journalId) {
    return {
      if (id != null) 'id': id,
      'journal_id': journalId,
      'account_id': accountId,
      'debit': debit,
      'credit': credit,
    };
  }

  factory BusinessJournalLine.fromMap(Map<String, dynamic> map, {String? accountName}) {
    return BusinessJournalLine(
      id: map['id'] as int?,
      journalId: map['journal_id'] as int?,
      accountId: map['account_id'] as int,
      accountName: accountName ?? map['account_name'] as String?,
      debit: (map['debit'] as num).toDouble(),
      credit: (map['credit'] as num).toDouble(),
    );
  }
}
