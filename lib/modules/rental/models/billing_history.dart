class RoomBillingHistory {
  final int? id;
  final int roomNumber;
  final String billingMonth; // 'YYYY-MM'
  final double prevReading;
  final double currReading;
  final double units;
  final double rate;
  final double elecCharges;
  final double waterCharges;
  final double otherCharges;
  final double total;
  final String paymentStatus; // 'Paid', 'Pending'
  final String? paymentDate;

  RoomBillingHistory({
    this.id,
    required this.roomNumber,
    required this.billingMonth,
    required this.prevReading,
    required this.currReading,
    required this.units,
    required this.rate,
    required this.elecCharges,
    required this.waterCharges,
    required this.otherCharges,
    required this.total,
    required this.paymentStatus,
    this.paymentDate,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'room_number': roomNumber,
      'billing_month': billingMonth,
      'prev_reading': prevReading,
      'curr_reading': currReading,
      'units': units,
      'rate': rate,
      'elec_charges': elecCharges,
      'water_charges': waterCharges,
      'other_charges': otherCharges,
      'total': total,
      'payment_status': paymentStatus,
      'payment_date': paymentDate,
    };
  }

  factory RoomBillingHistory.fromMap(Map<String, dynamic> map) {
    return RoomBillingHistory(
      id: map['id'] as int?,
      roomNumber: map['room_number'] as int,
      billingMonth: map['billing_month'] as String,
      prevReading: (map['prev_reading'] as num).toDouble(),
      currReading: (map['curr_reading'] as num).toDouble(),
      units: (map['units'] as num).toDouble(),
      rate: (map['rate'] as num).toDouble(),
      elecCharges: (map['elec_charges'] as num).toDouble(),
      waterCharges: (map['water_charges'] as num).toDouble(),
      otherCharges: (map['other_charges'] as num).toDouble(),
      total: (map['total'] as num).toDouble(),
      paymentStatus: map['payment_status'] as String,
      paymentDate: map['payment_date'] as String?,
    );
  }
}
