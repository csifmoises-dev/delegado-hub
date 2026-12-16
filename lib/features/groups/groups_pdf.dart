// lib/features/groups/groups_pdf.dart
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../census/pdf_output.dart';

import '../census/census_person.dart';
import 'group_members.dart';
import 'group_model.dart';

String _two(int n) => n.toString().padLeft(2, '0');

String _stamp() {
  final n = DateTime.now();
  return '${_two(n.day)}/${_two(n.month)}/${n.year} '
      '${_two(n.hour)}:${_two(n.minute)}';
}

pw.Widget _table(List<CensusPerson> people) => pw.TableHelper.fromTextArray(
  headers: const ['Nombre', 'Teléfono', 'Categorías', 'Centro', 'Servicio'],
  data: [
    for (final p in people)
      [
        p.name,
        p.phone,
        p.allCategories.join('; '),
        p.get(CensusKeys.center),
        p.get(CensusKeys.service),
      ],
  ],
  headerStyle: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
  cellStyle: const pw.TextStyle(fontSize: 8),
  headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
  cellPadding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 2),
  columnWidths: {
    0: const pw.FlexColumnWidth(3),
    1: const pw.FlexColumnWidth(1.3),
    2: const pw.FlexColumnWidth(3),
    3: const pw.FlexColumnWidth(2.5),
    4: const pw.FlexColumnWidth(2),
  },
);

Future<void> _show(String title, String file, List<pw.Widget> body) async {
  final stamp = _stamp();
  final theme = await loadPdfTheme();
  final doc = pw.Document(theme: theme);
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape, maxPages: 2000,
      margin: const pw.EdgeInsets.all(24),
      header: (_) => pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 8),
        child: pw.Text(
          '$title · $stamp',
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
      build: (_) => body,
    ),
  );
  final bytes = await doc.save();
  await savePdf(bytes, file);
}

Future<void> exportUngroupedPdf(List<CensusPerson> people) => _show(
  'Afiliados activos sin grupo · ${people.length} personas',
  'sin_grupo.pdf',
  [_table(people)],
);

Future<void> exportGroupsPdf(List<Group> groups, List<CensusPerson> people) {
  final sorted = [...groups]
    ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  final body = <pw.Widget>[];
  for (final g in sorted) {
    final m = membersOf(g, people)..sort((a, b) => a.name.compareTo(b.name));
    body.add(
      pw.Padding(
        padding: const pw.EdgeInsets.only(top: 12, bottom: 4),
        child: pw.Text(
          '${g.name} (${m.length})',
          style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
        ),
      ),
    );
    body.add(
      m.isEmpty
          ? pw.Text('Sin miembros', style: const pw.TextStyle(fontSize: 8))
          : _table(m),
    );
  }
  return _show(
    'Grupos y miembros · ${groups.length} grupos',
    'grupos_miembros.pdf',
    body,
  );
}