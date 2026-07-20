import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart';
import 'package:avm_app/modules/rental/models/rental_room.dart';

class PdfService {
  static Future<File> generateRentalReceipt(RentalRoom room, String month) async {
    final pdf = pw.Document();

    // Determine electricity description
    final double elecCharges = room.electricityCharges;
    final String elecDetails = room.unitsConsumed > 0
        ? 'Prev: ${room.previousReading.toStringAsFixed(1)} | Curr: ${room.currentReading.toStringAsFixed(1)}\nUnits: ${room.unitsConsumed.toStringAsFixed(1)} @ Rs. ${room.ratePerUnit.toStringAsFixed(1)}/unit'
        : 'Power Bill (Manual Entry)';

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Container(
            padding: const pw.EdgeInsets.all(32),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey300, width: 1),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // Header Banner
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'AVM RENTAL MANAGEMENT',
                          style: pw.TextStyle(
                            fontSize: 24,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.blue900,
                          ),
                        ),
                        pw.SizedBox(height: 6),
                        pw.Text(
                          'OFFICIAL RENT RECEIPT',
                          style: pw.TextStyle(
                            fontSize: 12,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.grey600,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ],
                    ),
                    pw.Container(
                      width: 70,
                      height: 70,
                      child: pw.BarcodeWidget(
                        barcode: pw.Barcode.qrCode(),
                        data: 'Room:${room.roomNumber}|Month:$month|Amount:${room.totalAmount}',
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 24),
                pw.Divider(thickness: 2, color: PdfColors.blue900),
                pw.SizedBox(height: 16),

                // Metadata Info Box
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('RECEIPT DETAILS', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.grey700, fontSize: 10)),
                        pw.SizedBox(height: 4),
                        pw.Text('Room Number: ${room.roomNumber}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                        pw.Text('Billing Month: $month'),
                        pw.Text('Receipt Date: ${DateTime.now().toLocal().toString().split(' ').first}'),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('TENANT DETAILS', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.grey700, fontSize: 10)),
                        pw.SizedBox(height: 4),
                        pw.Text('Name: ${room.tenantName ?? 'N/A'}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                        pw.Text('Phone: ${room.phone ?? 'N/A'}'),
                        if (room.aadhaar != null && room.aadhaar!.isNotEmpty)
                          pw.Text('Aadhaar: ${room.aadhaar}'),
                      ],
                    ),
                  ],
                ),
                pw.SizedBox(height: 24),
                pw.Divider(color: PdfColors.grey200),
                pw.SizedBox(height: 16),

                // Table breakdown
                pw.Text(
                  'BILLING BREAKDOWN',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11, color: PdfColors.grey700),
                ),
                pw.SizedBox(height: 8),
                pw.TableHelper.fromTextArray(
                  headers: ['Item Description', 'Particulars / Readings', 'Amount (INR)'],
                  data: [
                    ['Room Base Rent', 'Room occupancy charge', 'Rs. ${room.rentAmount.toStringAsFixed(2)}'],
                    ['Electricity Charges', elecDetails, 'Rs. ${elecCharges.toStringAsFixed(2)}'],
                    ['Water Charges', 'Water usage utilities', 'Rs. ${room.waterCharges.toStringAsFixed(2)}'],
                    ['Other Charges', 'Miscellaneous property fees', 'Rs. ${room.otherCharges.toStringAsFixed(2)}'],
                  ],
                  border: const pw.TableBorder(
                    horizontalInside: pw.BorderSide(color: PdfColors.grey200, width: 0.5),
                  ),
                  headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 10),
                  headerDecoration: const pw.BoxDecoration(color: PdfColors.blue900),
                  cellHeight: 32,
                  cellStyle: const pw.TextStyle(fontSize: 10),
                  cellAlignment: pw.Alignment.centerLeft,
                ),
                pw.SizedBox(height: 20),

                // Totals
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.end,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Row(
                          children: [
                            pw.Text('Total Paid: ', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14)),
                            pw.Text(
                              'Rs. ${room.totalAmount.toStringAsFixed(2)}',
                              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 16, color: PdfColors.green800),
                            ),
                          ],
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Payment Status: ${room.paymentStatus.toUpperCase()}',
                          style: pw.TextStyle(
                            fontSize: 10,
                            fontWeight: pw.FontWeight.bold,
                            color: room.paymentStatus == 'Paid' ? PdfColors.green800 : PdfColors.red800,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                pw.Spacer(),

                // Signatures
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('Thank you for your tenancy.', style: pw.TextStyle(fontStyle: pw.FontStyle.italic, fontSize: 9, color: PdfColors.grey600)),
                        pw.Text('This is a computer-generated offline receipt.', style: pw.TextStyle(fontSize: 8, color: PdfColors.grey500)),
                      ],
                    ),
                    pw.Column(
                      children: [
                        pw.SizedBox(width: 140, child: pw.Divider(thickness: 0.5, color: PdfColors.grey500)),
                        pw.SizedBox(height: 4),
                        pw.Text('Authorized Signature', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9, color: PdfColors.grey700)),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );

    final output = await getTemporaryDirectory();
    final file = File(join(output.path, 'Receipt_Room_${room.roomNumber}_$month.pdf'));
    await file.writeAsBytes(await pdf.save());
    return file;
  }
}
