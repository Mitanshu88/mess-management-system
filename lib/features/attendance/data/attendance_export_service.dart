import 'dart:convert';
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../domain/attendance_models.dart';

class AttendanceExportService {
  AttendanceExportService._();

  static String _csvCell(String value) => '"${value.replaceAll('"', '""')}"';

  static String toCsv(List<MemberAttendanceView> records) {
    final rows = <List<String>>[
      [
        'Date',
        'Meal',
        'Member Code',
        'Member Name',
        'Category',
        'Rate (INR)',
        'Status',
      ],
      ...records.map(
        (r) => [
          r.sessionDate,
          r.mealTypeName,
          r.memberCode,
          r.memberName,
          r.categoryName,
          (r.appliedRatePaise / 100).toStringAsFixed(2),
          r.status,
        ],
      ),
    ];

    return rows.map((row) => row.map(_csvCell).join(',')).join('\r\n');
  }

  /// Exports SpreadsheetML (.xls) compatible with Microsoft Excel & LibreOffice.
  static String toExcelXml(List<MemberAttendanceView> records) {
    String esc(String s) => const HtmlEscape().convert(s);
    final buffer = StringBuffer()
      ..writeln('<?xml version="1.0"?>')
      ..writeln(
        '<Workbook xmlns="urn:schemas-microsoft-com:office:spreadsheet" '
        'xmlns:ss="urn:schemas-microsoft-com:office:spreadsheet">',
      )
      ..writeln('<Worksheet ss:Name="Attendance"><Table>');

    void writeRow(List<String> cells) {
      buffer.write('<Row>');
      for (final c in cells) {
        buffer.write('<Cell><Data ss:Type="String">${esc(c)}</Data></Cell>');
      }
      buffer.writeln('</Row>');
    }

    writeRow([
      'Date',
      'Meal',
      'Member Code',
      'Member Name',
      'Category',
      'Rate (INR)',
      'Status',
    ]);
    for (final r in records) {
      writeRow([
        r.sessionDate,
        r.mealTypeName,
        r.memberCode,
        r.memberName,
        r.categoryName,
        (r.appliedRatePaise / 100).toStringAsFixed(2),
        r.status,
      ]);
    }

    buffer
      ..writeln('</Table></Worksheet>')
      ..writeln('</Workbook>');
    return buffer.toString();
  }

  static Future<Uint8List> toPdf(
    List<MemberAttendanceView> records, {
    required String title,
  }) async {
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Text(
            title,
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 12),
          pw.TableHelper.fromTextArray(
            headers: const [
              'Date',
              'Meal',
              'Code',
              'Member',
              'Category',
              'Rate',
              'Status',
            ],
            data: records
                .map(
                  (r) => [
                    r.sessionDate,
                    r.mealTypeName,
                    r.memberCode,
                    r.memberName,
                    r.categoryName,
                    (r.appliedRatePaise / 100).toStringAsFixed(2),
                    r.status,
                  ],
                )
                .toList(),
          ),
        ],
      ),
    );
    return doc.save();
  }
}
