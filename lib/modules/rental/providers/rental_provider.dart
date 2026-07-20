import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:avm_app/core/database/db_helper.dart';
import 'package:avm_app/modules/rental/models/rental_room.dart';
import 'package:avm_app/modules/rental/models/billing_history.dart';

class RentalState {
  final List<RentalRoom> rooms;
  final List<RoomBillingHistory> billingHistory;
  final bool isLoading;

  RentalState({
    this.rooms = const [],
    this.billingHistory = const [],
    this.isLoading = false,
  });

  RentalState copyWith({
    List<RentalRoom>? rooms,
    List<RoomBillingHistory>? billingHistory,
    bool? isLoading,
  }) {
    return RentalState(
      rooms: rooms ?? this.rooms,
      billingHistory: billingHistory ?? this.billingHistory,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class RentalNotifier extends StateNotifier<RentalState> {
  final _dbHelper = DatabaseHelper.instance;

  RentalNotifier() : super(RentalState()) {
    refresh();
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true);
    final db = await _dbHelper.database;

    // Load rooms sorted by room number
    final List<Map<String, dynamic>> roomMaps = await db.query(
      'rental_rooms',
      orderBy: 'room_number ASC',
    );
    final rooms = roomMaps.map((m) => RentalRoom.fromMap(m)).toList();

    // Load overall billing history
    final List<Map<String, dynamic>> billMaps = await db.query(
      'room_billing_history',
      orderBy: 'billing_month DESC, room_number ASC',
    );
    final history = billMaps.map((m) => RoomBillingHistory.fromMap(m)).toList();

    state = RentalState(
      rooms: rooms,
      billingHistory: history,
      isLoading: false,
    );
  }

  Future<void> updateRoomTenant(RentalRoom room) async {
    final db = await _dbHelper.database;
    await db.update(
      'rental_rooms',
      room.toMap(),
      where: 'room_number = ?',
      whereArgs: [room.roomNumber],
    );
    await refresh();
  }

  Future<bool> addRoom(int roomNumber) async {
    final db = await _dbHelper.database;
    final existing = await db.query(
      'rental_rooms',
      where: 'room_number = ?',
      whereArgs: [roomNumber],
    );
    if (existing.isNotEmpty) {
      return false;
    }
    await db.insert('rental_rooms', {
      'room_number': roomNumber,
      'tenant_name': '',
      'phone': '',
      'aadhaar': '',
      'rent_amount': 0.0,
      'advance_amount': 0.0,
      'move_in_date': '',
      'agreement_expiry': '',
      'electricity_meter_number': 'METER-$roomNumber',
      'previous_reading': 0.0,
      'current_reading': 0.0,
      'rate_per_unit': 10.0,
      'water_charges': 0.0,
      'other_charges': 0.0,
      'total_amount': 0.0,
      'payment_status': 'Vacant',
      'is_occupied': 0
    });
    await refresh();
    return true;
  }

  Future<void> deleteRoom(int roomNumber) async {
    final db = await _dbHelper.database;
    await db.delete(
      'rental_rooms',
      where: 'room_number = ?',
      whereArgs: [roomNumber],
    );
    await db.delete(
      'room_billing_history',
      where: 'room_number = ?',
      whereArgs: [roomNumber],
    );
    await refresh();
  }

  Future<void> checkoutTenant(int roomNumber) async {
    final db = await _dbHelper.database;
    await db.update(
      'rental_rooms',
      {
        'tenant_name': '',
        'phone': '',
        'aadhaar': '',
        'rent_amount': 0.0,
        'advance_amount': 0.0,
        'move_in_date': '',
        'agreement_expiry': '',
        'previous_reading': 0.0,
        'current_reading': 0.0,
        'water_charges': 0.0,
        'other_charges': 0.0,
        'total_amount': 0.0,
        'payment_status': 'Vacant',
        'is_occupied': 0
      },
      where: 'room_number = ?',
      whereArgs: [roomNumber],
    );
    await refresh();
  }

  Future<void> generateBill({
    required int roomNumber,
    required String billingMonth,
    required double newReading,
    required double elecCharges,
    required double waterCharges,
    required double otherCharges,
  }) async {
    final db = await _dbHelper.database;
    
    // 1. Fetch current room details
    final List<Map<String, dynamic>> rooms = await db.query(
      'rental_rooms',
      where: 'room_number = ?',
      whereArgs: [roomNumber],
    );
    if (rooms.isEmpty) return;
    
    final room = RentalRoom.fromMap(rooms.first);
    if (!room.isOccupied) return;

    // 2. Compute variables
    final prevReading = room.currentReading;
    final currReading = newReading >= prevReading ? newReading : prevReading;
    final units = currReading - prevReading;
    final total = room.rentAmount + elecCharges + waterCharges + otherCharges;

    // 3. Create billing record
    final bill = RoomBillingHistory(
      roomNumber: roomNumber,
      billingMonth: billingMonth,
      prevReading: prevReading,
      currReading: currReading,
      units: units,
      rate: room.ratePerUnit,
      elecCharges: elecCharges,
      waterCharges: waterCharges,
      otherCharges: otherCharges,
      total: total,
      paymentStatus: 'Pending',
    );

    await db.insert('room_billing_history', bill.toMap());

    // 4. Update room details with new values and pending status
    await db.update(
      'rental_rooms',
      {
        'previous_reading': prevReading,
        'current_reading': currReading,
        'water_charges': waterCharges,
        'other_charges': otherCharges,
        'total_amount': total,
        'payment_status': 'Pending',
      },
      where: 'room_number = ?',
      whereArgs: [roomNumber],
    );

    await refresh();
  }

  Future<void> recordPayment(int roomNumber, int billId, String paymentDate) async {
    final db = await _dbHelper.database;
    
    // 1. Update Room Billing History record
    await db.update(
      'room_billing_history',
      {
        'payment_status': 'Paid',
        'payment_date': paymentDate,
      },
      where: 'id = ?',
      whereArgs: [billId],
    );

    // 2. Update room status to 'Paid' and reset pending amount
    await db.update(
      'rental_rooms',
      {
        'payment_status': 'Paid',
        'total_amount': 0.0,
      },
      where: 'room_number = ?',
      whereArgs: [roomNumber],
    );

    // 3. Optional: Auto-create a ledger entry for rental business revenue
    // We will do this via the accounting provider or trigger double-entry journal logs

    await refresh();
  }
}

final rentalProvider = StateNotifierProvider<RentalNotifier, RentalState>((ref) {
  return RentalNotifier();
});
