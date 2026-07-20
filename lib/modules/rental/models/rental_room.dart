class RentalRoom {
  final int roomNumber;
  final String? tenantName;
  final String? phone;
  final String? aadhaar;
  final double rentAmount;
  final double advanceAmount;
  final String? moveInDate;
  final String? agreementExpiry;
  final String? electricityMeterNumber;
  final double previousReading;
  final double currentReading;
  final double ratePerUnit;
  final double waterCharges;
  final double otherCharges;
  final String paymentStatus; // 'Paid', 'Pending', 'Vacant'
  final bool isOccupied;

  RentalRoom({
    required this.roomNumber,
    this.tenantName,
    this.phone,
    this.aadhaar,
    this.rentAmount = 0.0,
    this.advanceAmount = 0.0,
    this.moveInDate,
    this.agreementExpiry,
    this.electricityMeterNumber,
    this.previousReading = 0.0,
    this.currentReading = 0.0,
    this.ratePerUnit = 10.0,
    this.waterCharges = 0.0,
    this.otherCharges = 0.0,
    required this.paymentStatus,
    required this.isOccupied,
  });

  // Getters for automatic calculation
  double get unitsConsumed => currentReading >= previousReading ? currentReading - previousReading : 0.0;
  double get electricityCharges => unitsConsumed * ratePerUnit;
  double get totalAmount => rentAmount + electricityCharges + waterCharges + otherCharges;

  Map<String, dynamic> toMap() {
    return {
      'room_number': roomNumber,
      'tenant_name': tenantName,
      'phone': phone,
      'aadhaar': aadhaar,
      'rent_amount': rentAmount,
      'advance_amount': advanceAmount,
      'move_in_date': moveInDate,
      'agreement_expiry': agreementExpiry,
      'electricity_meter_number': electricityMeterNumber,
      'previous_reading': previousReading,
      'current_reading': currentReading,
      'rate_per_unit': ratePerUnit,
      'water_charges': waterCharges,
      'other_charges': otherCharges,
      'total_amount': totalAmount, // Saved for quick lookup, though we can recalculate
      'payment_status': paymentStatus,
      'is_occupied': isOccupied ? 1 : 0,
    };
  }

  factory RentalRoom.fromMap(Map<String, dynamic> map) {
    return RentalRoom(
      roomNumber: map['room_number'] as int,
      tenantName: map['tenant_name'] as String?,
      phone: map['phone'] as String?,
      aadhaar: map['aadhaar'] as String?,
      rentAmount: (map['rent_amount'] as num? ?? 0).toDouble(),
      advanceAmount: (map['advance_amount'] as num? ?? 0).toDouble(),
      moveInDate: map['move_in_date'] as String?,
      agreementExpiry: map['agreement_expiry'] as String?,
      electricityMeterNumber: map['electricity_meter_number'] as String?,
      previousReading: (map['previous_reading'] as num? ?? 0).toDouble(),
      currentReading: (map['current_reading'] as num? ?? 0).toDouble(),
      ratePerUnit: (map['rate_per_unit'] as num? ?? 10.0).toDouble(),
      waterCharges: (map['water_charges'] as num? ?? 0).toDouble(),
      otherCharges: (map['other_charges'] as num? ?? 0).toDouble(),
      paymentStatus: map['payment_status'] as String? ?? 'Vacant',
      isOccupied: (map['is_occupied'] as int? ?? 0) == 1,
    );
  }
}
