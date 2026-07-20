import 'dart:async';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:avm_app/modules/rental/models/rental_room.dart';

class BluetoothPrinterService {
  static final BluetoothPrinterService instance = BluetoothPrinterService._init();
  BluetoothPrinterService._init();

  Stream<List<ScanResult>> get scanResults => FlutterBluePlus.scanResults;
  bool _isScanning = false;
  bool get isScanning => _isScanning;

  BluetoothDevice? _connectedDevice;
  BluetoothDevice? get connectedDevice => _connectedDevice;

  Future<void> startScan() async {
    if (_isScanning) return;
    _isScanning = true;
    await FlutterBluePlus.startScan(timeout: const Duration(seconds: 4));
    _isScanning = false;
  }

  Future<void> stopScan() async {
    await FlutterBluePlus.stopScan();
    _isScanning = false;
  }

  Future<bool> connectToDevice(BluetoothDevice device) async {
    try {
      await device.connect();
      _connectedDevice = device;
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<void> disconnect() async {
    if (_connectedDevice != null) {
      await _connectedDevice!.disconnect();
      _connectedDevice = null;
    }
  }

  // Generate ESC/POS commands for a rental room receipt
  List<int> _buildEscPosReceipt(RentalRoom room, String month, bool is80mm) {
    final List<int> bytes = [];

    // Initialize printer
    bytes.addAll([0x1B, 0x40]);

    // Align Center & Title Double Size
    bytes.addAll([0x1B, 0x61, 0x01]); // Center
    bytes.addAll([0x1D, 0x21, 0x11]); // Double height/width
    bytes.addAll('AVM APP RENT RECEIPT\n\n'.codeUnits);

    // Normal Text Size
    bytes.addAll([0x1D, 0x21, 0x00]);
    bytes.addAll('--------------------------------\n'.codeUnits);
    
    // Receipt Details
    bytes.addAll([0x1B, 0x61, 0x00]); // Left align
    bytes.addAll('Room Number: ${room.roomNumber}\n'.codeUnits);
    bytes.addAll('Tenant: ${room.tenantName ?? 'N/A'}\n'.codeUnits);
    bytes.addAll('Period: $month\n'.codeUnits);
    bytes.addAll('Date: ${DateTime.now().toLocal().toString().split(' ').first}\n'.codeUnits);
    bytes.addAll('--------------------------------\n'.codeUnits);

    // Details Grid
    bytes.addAll('Rent: Rs. ${room.rentAmount.toStringAsFixed(2)}\n'.codeUnits);
    bytes.addAll('Prev. Reading: ${room.previousReading}\n'.codeUnits);
    bytes.addAll('Curr. Reading: ${room.currentReading}\n'.codeUnits);
    bytes.addAll('Units Consumed: ${room.unitsConsumed}\n'.codeUnits);
    bytes.addAll('Elec. Charge: Rs. ${room.electricityCharges.toStringAsFixed(2)}\n'.codeUnits);
    bytes.addAll('Water Charge: Rs. ${room.waterCharges.toStringAsFixed(2)}\n'.codeUnits);
    bytes.addAll('Other Charge: Rs. ${room.otherCharges.toStringAsFixed(2)}\n'.codeUnits);
    bytes.addAll('--------------------------------\n'.codeUnits);

    // Total Amount Bold
    bytes.addAll([0x1B, 0x65, 0x01]); // Bold on
    bytes.addAll('TOTAL DUE: Rs. ${room.totalAmount.toStringAsFixed(2)}\n'.codeUnits);
    bytes.addAll('Status: ${room.paymentStatus.toUpperCase()}\n'.codeUnits);
    bytes.addAll([0x1B, 0x65, 0x00]); // Bold off
    bytes.addAll('--------------------------------\n\n'.codeUnits);

    bytes.addAll([0x1B, 0x61, 0x01]); // Center
    bytes.addAll('Thank You!\n\n\n'.codeUnits);
    
    // Feed 3 lines & Paper Cut
    bytes.addAll([0x1B, 0x64, 0x03]); // Feed 3 lines
    bytes.addAll([0x1D, 0x56, 0x41, 0x03]); // Paper cut
    
    return bytes;
  }

  Future<bool> printReceipt(RentalRoom room, String month, bool is80mm) async {
    if (_connectedDevice == null) return false;

    try {
      final services = await _connectedDevice!.discoverServices();
      BluetoothCharacteristic? writeCharacteristic;

      for (var service in services) {
        for (var char in service.characteristics) {
          if (char.properties.write || char.properties.writeWithoutResponse) {
            writeCharacteristic = char;
            break;
          }
        }
        if (writeCharacteristic != null) break;
      }

      if (writeCharacteristic == null) return false;

      final escPosBytes = _buildEscPosReceipt(room, month, is80mm);
      
      // Write in chunks of 20 bytes (BLE MTU limits)
      const chunkSize = 20;
      for (int i = 0; i < escPosBytes.length; i += chunkSize) {
        final end = (i + chunkSize < escPosBytes.length) ? i + chunkSize : escPosBytes.length;
        final chunk = escPosBytes.sublist(i, end);
        await writeCharacteristic.write(chunk, withoutResponse: true);
        await Future.delayed(const Duration(milliseconds: 10)); // Pause to prevent printer buffer overflow
      }

      return true;
    } catch (e) {
      return false;
    }
  }
}
