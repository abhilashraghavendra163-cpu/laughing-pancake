import 'dart:io';
import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart';
import 'package:avm_app/modules/personal_finance/models/transaction.dart';
import 'package:avm_app/modules/rental/models/rental_room.dart';
import 'package:avm_app/modules/crm/models/client.dart';

class ExcelService {
  static Future<File> exportTransactions(List<PersonalTransaction> transactions) async {
    final excel = Excel.createExcel();
    final sheet = excel['Transactions'];
    excel.delete('Sheet1'); // Remove default sheet

    // Header styling
    CellStyle headerStyle = CellStyle(
      bold: true,
      backgroundColorHex: '#1A237E', // Navy blue
      fontColorHex: '#FFFFFF',
    );

    // Headers
    sheet.appendRow([
      CellValue.value('ID'),
      CellValue.value('Date'),
      CellValue.value('Type'),
      CellValue.value('Category'),
      CellValue.value('Amount (INR)'),
      CellValue.value('Account'),
      CellValue.value('Notes'),
    ]);

    for (int i = 0; i < 7; i++) {
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0)).cellStyle = headerStyle;
    }

    // Rows
    for (var tx in transactions) {
      sheet.appendRow([
        CellValue.value(tx.id ?? 0),
        CellValue.value(tx.date.toString().split(' ').first),
        CellValue.value(tx.type.toUpperCase()),
        CellValue.value(tx.category),
        CellValue.value(tx.amount),
        CellValue.value(tx.account),
        CellValue.value(tx.notes ?? ''),
      ]);
    }

    final output = await getTemporaryDirectory();
    final file = File(join(output.path, 'Finance_Report_${DateTime.now().millisecondsSinceEpoch}.xlsx'));
    final fileBytes = excel.save();
    if (fileBytes != null) {
      await file.writeAsBytes(fileBytes);
    }
    return file;
  }

  static Future<File> exportRentalRooms(List<RentalRoom> rooms) async {
    final excel = Excel.createExcel();
    final sheet = excel['Rooms Details'];
    excel.delete('Sheet1');

    CellStyle headerStyle = CellStyle(
      bold: true,
      backgroundColorHex: '#2E7D32', // Green
      fontColorHex: '#FFFFFF',
    );

    sheet.appendRow([
      CellValue.value('Room No'),
      CellValue.value('Occupancy Status'),
      CellValue.value('Tenant Name'),
      CellValue.value('Phone'),
      CellValue.value('Aadhaar'),
      CellValue.value('Monthly Rent'),
      CellValue.value('Advance Amount'),
      CellValue.value('Move In Date'),
      CellValue.value('Exp. Reading'),
      CellValue.value('Curr. Reading'),
      CellValue.value('Units Consumed'),
      CellValue.value('Total Due Amount'),
      CellValue.value('Payment Status'),
    ]);

    for (int i = 0; i < 13; i++) {
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0)).cellStyle = headerStyle;
    }

    for (var r in rooms) {
      sheet.appendRow([
        CellValue.value(r.roomNumber),
        CellValue.value(r.isOccupied ? 'Occupied' : 'Vacant'),
        CellValue.value(r.tenantName ?? ''),
        CellValue.value(r.phone ?? ''),
        CellValue.value(r.aadhaar ?? ''),
        CellValue.value(r.rentAmount),
        CellValue.value(r.advanceAmount),
        CellValue.value(r.moveInDate ?? ''),
        CellValue.value(r.previousReading),
        CellValue.value(r.currentReading),
        CellValue.value(r.unitsConsumed),
        CellValue.value(r.totalAmount),
        CellValue.value(r.paymentStatus),
      ]);
    }

    final output = await getTemporaryDirectory();
    final file = File(join(output.path, 'Rental_Rooms_Report_${DateTime.now().millisecondsSinceEpoch}.xlsx'));
    final fileBytes = excel.save();
    if (fileBytes != null) {
      await file.writeAsBytes(fileBytes);
    }
    return file;
  }
}
