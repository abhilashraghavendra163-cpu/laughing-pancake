import 'package:flutter_test/flutter_test.dart';
import 'package:avm_app/modules/rental/models/rental_room.dart';

void main() {
  group('RentalRoom Billing Calculations Tests', () {
    test('Calculates units consumed correctly', () {
      final room = RentalRoom(
        roomNumber: 1,
        previousReading: 120.0,
        currentReading: 250.0,
        ratePerUnit: 10.0,
        rentAmount: 5000.0,
        paymentStatus: 'Vacant',
        isOccupied: true,
      );

      expect(room.unitsConsumed, 130.0);
    });

    test('Calculates electricity charges correctly', () {
      final room = RentalRoom(
        roomNumber: 2,
        previousReading: 1500.0,
        currentReading: 1650.0,
        ratePerUnit: 12.0,
        rentAmount: 6000.0,
        paymentStatus: 'Pending',
        isOccupied: true,
      );

      expect(room.electricityCharges, 1800.0); // 150 * 12
    });

    test('Calculates total amount correctly', () {
      final room = RentalRoom(
        roomNumber: 3,
        previousReading: 50.0,
        currentReading: 100.0,
        ratePerUnit: 8.0, // 50 * 8 = 400
        rentAmount: 4500.0,
        waterCharges: 200.0,
        otherCharges: 150.0,
        paymentStatus: 'Pending',
        isOccupied: true,
      );

      expect(room.totalAmount, 5250.0); // 4500 + 400 + 200 + 150
    });

    test('Returns 0 units consumed if current reading is less than previous', () {
      final room = RentalRoom(
        roomNumber: 4,
        previousReading: 500.0,
        currentReading: 450.0, // Rollover or error
        ratePerUnit: 10.0,
        rentAmount: 5000.0,
        paymentStatus: 'Pending',
        isOccupied: true,
      );

      expect(room.unitsConsumed, 0.0);
      expect(room.electricityCharges, 0.0);
      expect(room.totalAmount, 5000.0);
    });
  });
}
