// lib/features/census/census_pdf.dart
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'census_person.dart';

String _two(int n) => n.toString().padLeft(2, '0');

Future<void> exportCensusPdf(String title, List<CensusPerson> people) async {
  final now = DateTime.now();
  final stamp =
      '${_two(now.day)}/${_two(now.month)}/${now.year} ${_two(now.hour)}:${_two(now.minute)}';
  final doc = pw.Document();
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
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
          headers: const [
            'Nombre',
            'DNI',
            'Teléfono',
            'Categoría',
            'Centro',
            'Estado',
          ],
          data: [
            for (final p in people)
              [
                p.name,
                p.dni,
                p.phone,
                p.get(CensusKeys.category),
                p.get(CensusKeys.center),
                p.isActive ? 'ACTIVO' : 'BAJA',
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
            1: const pw.FlexColumnWidth(1.3),
            2: const pw.FlexColumnWidth(1.3),
            3: const pw.FlexColumnWidth(2),
            4: const pw.FlexColumnWidth(2.5),
            5: const pw.FlexColumnWidth(1),
          },
        ),
      ],
    ),
  );
  final bytes = await doc.save();
  await Printing.layoutPdf(
    name: 'listado_censo.pdf',
    onLayout: (_) async => bytes,
  );
}
