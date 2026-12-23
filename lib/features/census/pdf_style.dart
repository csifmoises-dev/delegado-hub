// lib/features/census/pdf_style.dart
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'pdf_output.dart';

const _verde = PdfColor.fromInt(0xFF085828);
const _verdeClaro = PdfColor.fromInt(0xFFEAF4EE);
const _magenta = PdfColor.fromInt(0xFFDE0C7E);

String _two(int n) => n.toString().padLeft(2, '0');

String pdfStamp() {
  final n = DateTime.now();
  return '${_two(n.day)}/${_two(n.month)}/${n.year} '
      '${_two(n.hour)}:${_two(n.minute)}';
}

/// Si el logo no se puede leer, el PDF sale sin el.
Future<pw.ImageProvider?> _logo() async {
  try {
    final d = await rootBundle.load('assets/logo/logo.jpg');
    return pw.MemoryImage(
      d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes),
    );
  } catch (_) {
    return null;
  }
}

pw.Widget _cabecera(pw.ImageProvider? logo, String title, String info) =>
    pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Row(
          children: [
            if (logo != null) ...[
              pw.Image(logo, width: 48, height: 48),
              pw.SizedBox(width: 12),
            ],
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'CSIF \u00b7 AGS Sur de Sevilla',
                    style: pw.TextStyle(
                      fontSize: 9,
                      color: _magenta,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    title,
                    style: pw.TextStyle(
                      fontSize: 15,
                      color: _verde,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(info, style: const pw.TextStyle(fontSize: 9)),
                ],
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 6),
        pw.Row(
          children: [
            pw.Expanded(child: pw.Container(height: 2.5, color: _verde)),
            pw.Container(width: 90, height: 2.5, color: _magenta),
          ],
        ),
        pw.SizedBox(height: 10),
      ],
    );

/// Tabla comun; la fila de titulos se repite en cada pagina.
pw.Widget csifTable(
  List<String> headers,
  List<List<String>> data, {
  Map<int, pw.TableColumnWidth>? widths,
}) => pw.TableHelper.fromTextArray(
  headers: headers,
  data: data,
  columnWidths: widths,
  border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
  headerStyle: pw.TextStyle(
    fontSize: 8,
    color: PdfColors.white,
    fontWeight: pw.FontWeight.bold,
  ),
  headerDecoration: const pw.BoxDecoration(color: _verde),
  cellStyle: const pw.TextStyle(fontSize: 8),
  oddRowDecoration: const pw.BoxDecoration(color: _verdeClaro),
  cellPadding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 2),
);

/// Titulo de apartado; salta de pagina si no cabe nada debajo.
List<pw.Widget> csifSection(String title) => [
  pw.NewPage(freeSpace: 60),
  pw.SizedBox(height: 12),
  pw.Text(
    title,
    style: pw.TextStyle(
      fontSize: 11,
      color: _verde,
      fontWeight: pw.FontWeight.bold,
    ),
  ),
  pw.SizedBox(height: 4),
];

Future<void> saveCsifPdf(
  String title,
  String info,
  String fileName,
  List<pw.Widget> body,
) async {
  final doc = pw.Document(theme: await loadPdfTheme());
  final logo = await _logo();
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      maxPages: 2000,
      margin: const pw.EdgeInsets.all(24),
      header: (c) => c.pageNumber == 1
          ? _cabecera(logo, title, info)
          : pw.SizedBox(),
      footer: (c) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text(
          'P\u00e1g. ${c.pageNumber}/${c.pagesCount}',
          style: const pw.TextStyle(fontSize: 8),
        ),
      ),
      build: (_) => body,
    ),
  );
  await savePdf(await doc.save(), fileName);
}