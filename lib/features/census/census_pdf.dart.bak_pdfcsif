// lib/features/census/census_pdf.dart
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'census_person.dart';
import 'pdf_output.dart';

String _two(int n) => n.toString().padLeft(2, '0');

Future<void> exportCensusPdf(String title, List<CensusPerson> people, {bool ubicacion = false}) async {
  final now = DateTime.now();
  final stamp =
      '${_two(now.day)}/${_two(now.month)}/${now.year} ${_two(now.hour)}:${_two(now.minute)}';
  final theme = await loadPdfTheme();
  final doc = pw.Document(theme: theme);
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      maxPages: 2000,
      margin: const pw.EdgeInsets.all(24),
      header: (_) => pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 8),
        child: pw.Text(
          '$title · ${people.length} personas · $stamp',
          style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
        ),
      ),
      footer: (c) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text(
          'Pág. ${c.pageNumber}/${c.pagesCount}',
          style: const pw.TextStyle(fontSize: 8),
        ),
      ),
      build: (_) => [
        pw.TableHelper.fromTextArray(
          headers: [
            'Nombre',
            'Teléfono',
            'Categoría',
            'Centro',
            'Servicio',
            ubicacion ? 'Nueva ubicación' : 'Estado',
          ],
          data: [
            for (final p in people)
              [
                p.name,
                p.phone,
                p.get(CensusKeys.category),
                p.get(CensusKeys.center),
                p.get(CensusKeys.service),
                ubicacion ? '' : (p.isActive ? 'ACTIVO' : 'BAJA'),
              ],
          ],
          headerStyle: pw.TextStyle(
            fontSize: 8,
            fontWeight: pw.FontWeight.bold,
          ),
          cellStyle: const pw.TextStyle(fontSize: 8),
          headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
          cellPadding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 2),
          columnWidths: {
            0: const pw.FlexColumnWidth(3),
            1: const pw.FlexColumnWidth(1.4),
            2: const pw.FlexColumnWidth(2.5),
            3: const pw.FlexColumnWidth(3),
            4: const pw.FlexColumnWidth(2.5),
            5: pw.FlexColumnWidth(ubicacion ? 3 : 1),
          },
        ),
      ],
    ),
  );
  final bytes = await doc.save();
  await savePdf(bytes, pdfFileName(title));
}