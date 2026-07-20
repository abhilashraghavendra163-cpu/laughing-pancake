class AppDocument {
  final int? id;
  final String name;
  final String type; // 'Aadhaar', 'PAN', 'Passport', 'Driving Licence', 'RC', 'Insurance', 'Rental Agreement', 'Salary Slip', 'Bill', 'Invoice', 'Other'
  final String filePath; // Local file system path
  final DateTime uploadDate;
  final String? notes;

  AppDocument({
    this.id,
    required this.name,
    required this.type,
    required this.filePath,
    required this.uploadDate,
    this.notes,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'type': type,
      'file_path': filePath,
      'upload_date': uploadDate.toIso8601String(),
      'notes': notes,
    };
  }

  factory AppDocument.fromMap(Map<String, dynamic> map) {
    return AppDocument(
      id: map['id'] as int?,
      name: map['name'] as String,
      type: map['type'] as String,
      filePath: map['file_path'] as String,
      uploadDate: DateTime.parse(map['upload_date'] as String),
      notes: map['notes'] as String?,
    );
  }
}
