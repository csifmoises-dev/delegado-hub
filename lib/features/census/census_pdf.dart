// lib/features/census/census_pdf.dart
import 'package:pdf/widgets.dart' as pw;

import 'census_person.dart';
import 'pdf_output.dart';
import 'pdf_style.dart';

Future<void> exportCensusPdf(
  String title,
  List<CensusPerson> people, {
  bool ubicacion = false,
}) => saveCsifPdf(
  title,
  '${people.length} personas \u00b7 ${pdfStamp()}',
  pdfFileName(title),
  [
    csifTable(
      [
        'Nombre',
        'Tel\u00e9fono',
        'Categor\u00eda',
        'Centro',
        'Servicio',
        ubicacion ? 'Nueva ubicaci\u00f3n' : 'Estado',
      ],
      [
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
      widths: {
        0: const pw.FlexColumnWidth(3),
        1: const pw.FlexColumnWidth(1.4),
        2: const pw.FlexColumnWidth(2.5),
        3: const pw.FlexColumnWidth(3),
        4: const pw.FlexColumnWidth(2.5),
        5: pw.FlexColumnWidth(ubicacion ? 3 : 1),
      },
    ),
  ],
);