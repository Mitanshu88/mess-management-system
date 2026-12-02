import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/utilities/pdf_font_loader.dart';
import '../domain/member_models.dart';

class MemberExportService {
  MemberExportService._();

  static String _csvCell(String value) {
    final escaped = value.replaceAll('"', '""');
    return '"$escaped"';
  }

  static String toCsv(List<MemberListItem> members) {
    final rows = <List<String>>[
      [
        'Member Code',
        'Full Name',
        'Category',
        'Status',
        'Joining Date',
        'Primary Phone',
        'Rank/Designation',
        'Department/Unit',
      ],
      ...members.map(
        (m) => [
          m.memberCode,
          m.fullName,
          m.categoryName,
          m.status,
          m.joiningDate,
          m.primaryPhone ?? '',
          m.rankDesignation ?? '',
          m.departmentUnit ?? '',
        ],
      ),
    ];

    return rows.map((row) => row.map(_csvCell).join(',')).join('\r\n');
  }

  static Future<Uint8List> buildMemberDetailPdf(MemberDetail member) async {
    final theme = await PdfFontLoader.loadTheme();
    final doc = pw.Document(theme: theme);

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'MESS – Member Profile',
              style: pw.TextStyle(
                fontSize: 20,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 8),
            pw.Divider(),
            pw.SizedBox(height: 12),
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      _pdfRow('Member Code', member.memberCode),
                      _pdfRow('Full Name', member.fullName),
                      _pdfRow('Category', member.categoryName),
                      _pdfRow('Status', member.status),
                      _pdfRow('Joining Date', member.joiningDate),
                      if (member.rankDesignation != null)
                        _pdfRow('Rank / Designation', member.rankDesignation!),
                      if (member.departmentUnit != null)
                        _pdfRow('Department / Unit', member.departmentUnit!),
                      if (member.email != null)
                        _pdfRow('Email', member.email!),
                      if (member.address != null)
                        _pdfRow('Address', member.address!),
                    ],
                  ),
                ),
                if (member.activeQr != null)
                  pw.Container(
                    padding: const pw.EdgeInsets.all(8),
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(color: PdfColors.grey400),
                    ),
                    child: pw.Column(
                      children: [
                        pw.BarcodeWidget(
                          barcode: pw.Barcode.qrCode(),
                          data: member.activeQr!.qrPayload,
                          width: 110,
                          height: 110,
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          '${member.memberCode} (v${member.activeQr!.qrVersion})',
                          style: const pw.TextStyle(fontSize: 9),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            pw.SizedBox(height: 16),
            pw.Text(
              'Contacts',
              style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 4),
            if (member.contacts.isEmpty)
              pw.Text('No contacts recorded.')
            else
              ...member.contacts.map(
                (c) => pw.Text(
                  '${c.contactType}: ${c.phoneNumber}'
                  '${c.isPrimary ? ' (Primary)' : ''}',
                ),
              ),
          ],
        ),
      ),
    );

    return doc.save();
  }

  static pw.Widget _pdfRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 4),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 130,
            child: pw.Text(
              '$label:',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.Expanded(child: pw.Text(value)),
        ],
      ),
    );
  }
}
