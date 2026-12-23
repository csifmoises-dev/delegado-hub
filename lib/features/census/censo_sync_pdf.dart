// lib/features/census/censo_sync_pdf.dart
import 'package:pdf/widgets.dart' as pw;

import 'pdf_output.dart';
import 'pdf_style.dart';

double _w(String h) {
  final f = h.toLowerCase();
  if (f.startsWith('dni') || f.startsWith('tel') || f.startsWith('ya')) {
    return 1.4;
  }
  if (f.startsWith('nombre') || f.startsWith('centro') || f.startsWith('en ')) {
    return 3;
  }
  return 2.5;
}

List<String> _fit(List<String> r, int n) => [
  for (var i = 0; i < n; i++) i < r.length ? r[i] : '',
];

/// PDF con todos los apartados del informe, cada uno en columnas.
/// tables: (titulo, cabeceras, filas)
Future<void> exportSyncPdf(
  String fileName,
  String summary,
  List<(String, List<String>, List<List<String>>)> tables,
) => saveCsifPdf(
  'Sincronizar con el Censo Nuevo',
  '$fileName \u00b7 ${pdfStamp()}',
  pdfFileName('Sincronizar censo $fileName'),
  [
    pw.Text(summary, style: const pw.TextStyle(fontSize: 9)),
    for (final s in tables)
      if (s.$3.isNotEmpty) ...[
        ...csifSection('${s.$1} \u00b7 ${s.$3.length}'),
        csifTable(
          ['#', ...s.$2],
          [
            for (var i = 0; i < s.$3.length; i++)
              ['${i + 1}', ..._fit(s.$3[i], s.$2.length)],
          ],
          widths: {
            0: const pw.FixedColumnWidth(26),
            for (var i = 0; i < s.$2.length; i++)
              i + 1: pw.FlexColumnWidth(_w(s.$2[i])),
          },
        ),
      ],
  ],
);