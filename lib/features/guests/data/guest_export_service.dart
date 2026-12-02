import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/utilities/pdf_font_loader.dart';
import '../domain/guest_models.dart';

class GuestExportService {
  GuestExportService._();

  static Future<Uint8List> buildGuestPassPdf({
    required GuestVisitView visit,
    required String qrPayload,
  }) async {
    final theme = await PdfFontLoader.loadTheme();
    final doc = pw.Document(theme: theme);

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a5,
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'MESS - Guest Meal Pass',
              style: pw.TextStyle(
                fontSize: 18,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 8),
            pw.Divider(),
            pw.SizedBox(height: 12),
            pw.Text('Guest Name: ${visit.guestName}'),
            pw.Text('Type: ${visit.guestType}'),
            pw.Text(
              'Sponsor: ${visit.sponsorMemberCode} - ${visit.sponsorMemberName}',
            ),
            pw.Text('Valid: ${visit.visitStartDate} to ${visit.visitEndDate}'),
            pw.Text('Meals: ${visit.mealTypeNames.join(', ')}'),
            pw.Text('Billing: ${visit.billingMode}'),
            pw.SizedBox(height: 16),
            pw.Center(
              child: pw.BarcodeWidget(
                barcode: pw.Barcode.qrCode(),
                data: qrPayload,
                width: 140,
                height: 140,
              ),
            ),
          ],
        ),
      ),
    );

    return doc.save();
  }
}
