import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Judul tampilan untuk tiap jenis laporan yang tersedia di server.
const petaJudulLaporan = <String, String>{
  'harian': 'Laporan Harian',
  'bulanan': 'Laporan Bulanan',
  'pelanggan': 'Laporan Per Pelanggan',
  'saldo_beras': 'Laporan Saldo Beras',
  'produksi': 'Laporan Produksi',
  'hak-operator': 'Laporan Hak Operator',
  'keuangan': 'Laporan Keuangan',
};

String angkaLaporan(dynamic value) {
  final n = value is num ? value.toDouble() : double.tryParse('$value') ?? 0;
  return n % 1 == 0 ? n.toInt().toString() : n.toStringAsFixed(2);
}

Future<Uint8List> bangunPdfLaporan({
  required String judul,
  required String periode,
  required String satuan,
  required List<Map<String, dynamic>> baris,
  required Map<String, dynamic> ringkasan,
}) async {
  final dokumen = pw.Document(
    title: judul,
    author: 'Huller Abang',
  );

  dokumen.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      build: (_) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text('HULLER ABANG',
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 4),
          pw.Text(judul,
              style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
          pw.Text('Periode: $periode',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
          pw.SizedBox(height: 16),
          pw.TableHelper.fromTextArray(
            headers: [
              'No',
              'Keterangan',
              'Masuk ($satuan)',
              'Keluar ($satuan)',
              'Saldo ($satuan)',
            ],
            data: [
              for (var i = 0; i < baris.length; i++)
                [
                  '${i + 1}',
                  '${baris[i]['label'] ?? '-'}',
                  angkaLaporan(baris[i]['masuk']),
                  angkaLaporan(baris[i]['keluar']),
                  angkaLaporan(baris[i]['saldo']),
                ],
            ],
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
              fontSize: 9,
            ),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.teal700),
            cellStyle: const pw.TextStyle(fontSize: 9),
            cellAlignments: {
              0: pw.Alignment.center,
              1: pw.Alignment.centerLeft,
              2: pw.Alignment.centerRight,
              3: pw.Alignment.centerRight,
              4: pw.Alignment.centerRight,
            },
            headerAlignments: {
              0: pw.Alignment.center,
              1: pw.Alignment.centerLeft,
              2: pw.Alignment.centerRight,
              3: pw.Alignment.centerRight,
              4: pw.Alignment.centerRight,
            },
            cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
          ),
          pw.SizedBox(height: 16),
          pw.Text('Ringkasan',
              style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          ...ringkasan.entries.map(
            (e) => pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 2),
              child: pw.Row(
                children: [
                  pw.SizedBox(width: 180, child: pw.Text(_cantikkanKunci(e.key))),
                  pw.Text(angkaLaporan(e.value)),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );

  return dokumen.save();
}

Uint8List bangunXlsxLaporan({
  required String judul,
  required String periode,
  required String satuan,
  required List<Map<String, dynamic>> baris,
}) {
  final header = [
    'No',
    'Keterangan',
    'Masuk ($satuan)',
    'Keluar ($satuan)',
    'Saldo ($satuan)',
  ];
  final barisTabung = <List<String>>[
    header,
    for (var i = 0; i < baris.length; i++)
      [
        '${i + 1}',
        '${baris[i]['label'] ?? '-'}',
        angkaLaporan(baris[i]['masuk']),
        angkaLaporan(baris[i]['keluar']),
        angkaLaporan(baris[i]['saldo']),
      ],
  ];

  final xml = StringBuffer()
    ..writeln('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>')
    ..writeln('<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">')
    ..writeln('<sheetViews><sheetView workbookViewId="0">'
        '<pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/>'
        '</sheetView></sheetViews>')
    ..writeln('<cols>'
        '<col min="1" max="1" width="6" customWidth="1"/>'
        '<col min="2" max="2" width="32" customWidth="1"/>'
        '<col min="3" max="5" width="18" customWidth="1"/>'
        '</cols>')
    ..writeln('<sheetData>');

  for (var r = 0; r < barisTabung.length; r++) {
    xml.writeln('<row r="${r + 1}">');
    for (var c = 0; c < barisTabung[r].length; c++) {
      const kolom = ['A', 'B', 'C', 'D', 'E'];
      final ref = '${kolom[c]}${r + 1}';
      final nilai = barisTabung[r][c];
      final gaya = r == 0 ? ' s="1"' : '';
      if (r > 0 && c >= 2) {
        xml.writeln('<c r="$ref"$gaya><v>$nilai</v></c>');
      } else {
        xml.writeln('<c r="$ref"$gaya t="inlineStr"><is><t>${_escapeXml(nilai)}</t></is></c>');
      }
    }
    xml.writeln('</row>');
  }
  xml
    ..writeln('</sheetData>')
    ..writeln('</worksheet>');

  final berkas = Archive()
    ..addFile(_berkasXml(
      '[Content_Types].xml',
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
      '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
      '<Default Extension="xml" ContentType="application/xml"/>'
      '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
      '<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'
      '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>'
      '</Types>',
    ))
    ..addFile(_berkasXml(
      '_rels/.rels',
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>'
      '</Relationships>',
    ))
    ..addFile(_berkasXml(
      'xl/workbook.xml',
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
      'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
      '<sheets><sheet name="${_escapeXml(_potongNama('$judul $periode'))}" '
      'sheetId="1" r:id="rId1"/></sheets></workbook>',
    ))
    ..addFile(_berkasXml(
      'xl/_rels/workbook.xml.rels',
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>'
      '<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>'
      '</Relationships>',
    ))
    ..addFile(_berkasXml(
      'xl/styles.xml',
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
      '<fonts count="2"><font><sz val="11"/><name val="Calibri"/></font>'
      '<font><b/><sz val="11"/><name val="Calibri"/></font></fonts>'
      '<fills count="1"><fill><patternFill patternType="none"/></fill></fills>'
      '<borders count="1"><border/></borders>'
      '<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>'
      '<cellXfs count="2">'
      '<xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>'
      '<xf numFmtId="0" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1"/>'
      '</cellXfs></styleSheet>',
    ))
    ..addFile(_berkasXml('xl/worksheets/sheet1.xml', xml.toString()));

  return Uint8List.fromList(ZipEncoder().encode(berkas));
}

ArchiveFile _berkasXml(String nama, String isi) {
  final byte = Uint8List.fromList(utf8.encode(isi));
  return ArchiveFile(nama, byte.length, byte);
}

String _escapeXml(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&apos;');

String _potongNama(String s) => s.length > 31 ? s.substring(0, 31) : s;

String _cantikkanKunci(String k) => k.replaceAll('_', ' ').split(' ').map((p) {
  if (p.isEmpty) return p;
  return p[0].toUpperCase() + p.substring(1);
}).join(' ');
