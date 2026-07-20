class Client {
  final int? id;
  final String name;
  final String? phone;
  final String? email;
  final String? address;
  final String? serviceTaken;
  final String? sipDetails;
  final String? insuranceDetails;
  final String? fdDetails;
  final String? meetingNotes;
  final DateTime? followUpDate;
  final String? customNotes; // Free-form blank notes for manual entry

  Client({
    this.id,
    required this.name,
    this.phone,
    this.email,
    this.address,
    this.serviceTaken,
    this.sipDetails,
    this.insuranceDetails,
    this.fdDetails,
    this.meetingNotes,
    this.followUpDate,
    this.customNotes,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'phone': phone,
      'email': email,
      'address': address,
      'service_taken': serviceTaken,
      'sip_details': sipDetails,
      'insurance_details': insuranceDetails,
      'fd_details': fdDetails,
      'meeting_notes': meetingNotes,
      'follow_up_date': followUpDate?.toIso8601String(),
      'custom_notes': customNotes,
    };
  }

  factory Client.fromMap(Map<String, dynamic> map) {
    return Client(
      id: map['id'] as int?,
      name: map['name'] as String,
      phone: map['phone'] as String?,
      email: map['email'] as String?,
      address: map['address'] as String?,
      serviceTaken: map['service_taken'] as String?,
      sipDetails: map['sip_details'] as String?,
      insuranceDetails: map['insurance_details'] as String?,
      fdDetails: map['fd_details'] as String?,
      meetingNotes: map['meeting_notes'] as String?,
      followUpDate: map['follow_up_date'] != null ? DateTime.parse(map['follow_up_date'] as String) : null,
      customNotes: map['custom_notes'] as String?,
    );
  }
}
