import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/utilities/pdf_font_loader.dart';
import '../domain/payment_models.dart';

class ReceiptExportService {
  ReceiptExportService._();

  static Future<Uint8List> buildPaymentReceiptPdf(
    PaymentSummaryView payment,
  ) async {
    final theme = await PdfFontLoader.loadTheme();
    final doc = pw.Document(theme: theme);

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a5,
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'MESS - Payment Receipt',
              style: pw.TextStyle(
                fontSize: 18,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 6),
            pw.Divider(),
            pw.SizedBox(height: 10),
            pw.Text('Receipt No: ${payment.receiptNo}'),
            pw.Text('Date: ${payment.paymentDate}'),
            pw.Text('Payer Type: ${payment.payerType}'),
            if (payment.memberName != null)
              pw.Text('Member: ${payment.memberName}'),
            pw.Text(
              'Amount Paid: INR ${(payment.totalAmountPaise / 100).toStringAsFixed(2)}',
            ),
            pw.Text('Status: ${payment.status}'),
            pw.SizedBox(height: 12),
            pw.Text(
              'Print Count: ${payment.printCount}',
              style: const pw.TextStyle(fontSize: 9),
            ),
          ],
        ),
      ),
    );

    return doc.save();
  }
}
