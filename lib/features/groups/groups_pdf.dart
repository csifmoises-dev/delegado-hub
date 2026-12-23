// lib/features/groups/groups_pdf.dart
import 'package:pdf/widgets.dart' as pw;

import '../census/census_person.dart';
import '../census/pdf_style.dart';
import 'group_members.dart';
import 'group_model.dart';

pw.Widget _table(List<CensusPerson> people) => csifTable(
  ['Nombre', 'Tel\u00e9fono', 'Categor\u00edas', 'Centro', 'Servicio'],
  [
    for (final p in people)
      [
        p.name,
        p.phone,
        p.allCategories.join('; '),
        p.get(CensusKeys.center),
        p.get(CensusKeys.service),
      ],
  ],
  widths: {
    0: const pw.FlexColumnWidth(3),
    1: const pw.FlexColumnWidth(1.3),
    2: const pw.FlexColumnWidth(3),
    3: const pw.FlexColumnWidth(2.5),
    4: const pw.FlexColumnWidth(2),
  },
);

Future<void> exportUngroupedPdf(List<CensusPerson> people) => saveCsifPdf(
  'Afiliados activos sin grupo',
  '${people.length} personas \u00b7 ${pdfStamp()}',
  'sin_grupo.pdf',
  [_table(people)],
);

Future<void> exportGroupsPdf(List<Group> groups, List<CensusPerson> people) {
  final sorted = [...groups]
    ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  final body = <pw.Widget>[];
  for (final g in sorted) {
    final m = membersOf(g, people)..sort((a, b) => a.name.compareTo(b.name));
    body.addAll(csifSection('${g.name} (${m.length})'));
    body.add(
      m.isEmpty
          ? pw.Text('Sin miembros', style: const pw.TextStyle(fontSize: 8))
          : _table(m),
    );
  }
  return saveCsifPdf(
    'Grupos y miembros',
    '${groups.length} grupos \u00b7 ${pdfStamp()}',
    'grupos_miembros.pdf',
    body,
  );
}