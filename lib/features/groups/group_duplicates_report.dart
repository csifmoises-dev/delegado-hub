// lib/features/groups/group_duplicates_report.dart
import 'group_model.dart';

String _k(String s) {
  const from =
      '\u00e1\u00e0\u00e4\u00e2\u00e9\u00e8\u00eb\u00ea\u00ed\u00ec\u00ef\u00ee\u00f3\u00f2\u00f6\u00f4\u00fa\u00f9\u00fc\u00fb\u00f1';
  const to = 'aaaaeeeeiiiioooouuuun';
  var r = s.toLowerCase().trim();
  for (var i = 0; i < from.length; i++) {
    r = r.replaceAll(from[i], to[i]);
  }
  return r.replaceAll(RegExp(r'[^a-z0-9]'), '');
}

String _sig(Group g) {
  String n(List<String> l) => ([...l.map(_k)]..sort()).join(',');
  return [g.areas, g.centers, g.categories, g.links].map(n).join('|');
}

String _desc(Group g) {
  if (g.legacy) return 'FORMATO ANTIGUO';
  if (g.coversAll) return 'TODOS';
  final p = <String>[];
  if (g.areas.isNotEmpty) p.add('ambito=${g.areas.join("/")}');
  if (g.centers.isNotEmpty) p.add('centros=${g.centers.join("/")}');
  if (g.links.isNotEmpty) p.add('vinc=${g.links.join("/")}');
  if (g.categories.isNotEmpty) p.add('cat=${g.categories.join("/")}');
  return p.join(' ; ');
}

String _line(Group g) =>
    '${g.name} | id=${g.id} | canal=${g.telegramChatId.isEmpty ? "-" : g.telegramChatId} | ${_desc(g)}';

String buildDuplicatesReport(List<Group> groups) {
  final b = StringBuffer();
  b.writeln('=== INFORME DE GRUPOS (${groups.length}) ===');

  void section(String title, Map<String, List<Group>> m) {
    final dups = m.entries.where((e) => e.value.length > 1).toList();
    b.writeln('');
    b.writeln('--- $title: ${dups.length} casos ---');
    for (final e in dups) {
      b.writeln('* ${e.value.length} grupos:');
      for (final g in e.value) {
        b.writeln('    ${_line(g)}');
      }
    }
  }

  final byChat = <String, List<Group>>{};
  final byName = <String, List<Group>>{};
  final bySig = <String, List<Group>>{};
  for (final g in groups) {
    if (g.telegramChatId.isNotEmpty) {
      (byChat[g.telegramChatId] ??= []).add(g);
    }
    (byName[_k(g.name)] ??= []).add(g);
    if (!g.legacy) (bySig[_sig(g)] ??= []).add(g);
  }
  section('MISMO CANAL', byChat);
  section('MISMO NOMBRE', byName);
  section('MISMOS FILTROS', bySig);

  final noChat = groups.where((g) => g.telegramChatId.isEmpty).toList();
  b.writeln('');
  b.writeln('--- SIN CANAL: ${noChat.length} ---');
  for (final g in noChat) {
    b.writeln('    ${_line(g)}');
  }
  final old = groups.where((g) => g.legacy).toList();
  b.writeln('');
  b.writeln('--- FORMATO ANTIGUO: ${old.length} ---');
  for (final g in old) {
    b.writeln('    ${_line(g)}');
  }

  final all = [...groups]..sort((a, c) => _k(a.name).compareTo(_k(c.name)));
  b.writeln('');
  b.writeln('--- LISTADO COMPLETO ---');
  for (final g in all) {
    b.writeln(_line(g));
  }
  return b.toString();
}