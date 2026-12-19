// lib/features/census/censo_sync_pdf.dart
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'pdf_output.dart';

String _two(int n) => n.toString().padLeft(2, '0');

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
) async {
  final now = DateTime.now();
  final stamp =
      '${_two(now.day)}/${_two(now.month)}/${now.year} ${_two(now.hour)}:${_two(now.minute)}';
  final theme = await loadPdfTheme();
  final doc = pw.Document(theme: theme);
  final shown = [
    for (final s in tables)
      if (s.$3.isNotEmpty) s,
  ];
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      maxPages: 2000,
      margin: const pw.EdgeInsets.all(24),
      header: (_) => pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 8),
        child: pw.Text(
          'Sincronizar con el Censo Nuevo \u00B7 $fileName \u00B7 $stamp',
          style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
        ),
      ),
      footer: (c) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text(
          'P\u00E1g. ${c.pageNumber}/${c.pagesCount}',
          style: const pw.TextStyle(fontSize: 8),
        ),
      ),
      build: (_) => [
        pw.Text(summary, style: const pw.TextStyle(fontSize: 9)),
        for (final s in shown) ...[
          pw.SizedBox(height: 12),
          pw.Text(
            '${s.$1} \u00B7 ${s.$3.length}',
            style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          pw.TableHelper.fromTextArray(
            headers: ['#', ...s.$2],
            data: [
              for (var i = 0; i < s.$3.length; i++)
                ['${i + 1}', ..._fit(s.$3[i], s.$2.length)],
            ],
            headerStyle: pw.TextStyle(
              fontSize: 8,
              fontWeight: pw.FontWeight.bold,
            ),
            cellStyle: const pw.TextStyle(fontSize: 8),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
            cellPadding: const pw.EdgeInsets.symmetric(
              horizontal: 3,
              vertical: 2,
            ),
            columnWidths: {
              0: const pw.FixedColumnWidth(26),
              for (var i = 0; i < s.$2.length; i++)
                i + 1: pw.FlexColumnWidth(_w(s.$2[i])),
            },
          ),
        ],
      ],
    ),
  );
  final bytes = await doc.save();
  await savePdf(bytes, pdfFileName('Sincronizar censo $fileName'));
}