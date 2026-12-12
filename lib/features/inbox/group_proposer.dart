// lib/features/inbox/group_proposer.dart
import '../groups/group_model.dart';
import '../groups/group_sections.dart';
import '../groups/group_terms.dart';

enum ProposalKind { categories, colectivo, general, none }

/// Resultado de leer un cartel. [safe] = se puede enviar sin revisar.
class Proposal {
  const Proposal(this.kind, this.groups, {this.safe = false, this.note = ''});

  final ProposalKind kind;
  final List<Group> groups;
  final bool safe;
  final String note;
}

/// Palabras de enlace que pueden aparecer o faltar entre dos palabras del nombre.
const _conn = r'(?: (?:de|del|en|la|las|el|los|y|e|para))*';
const _connWords = {'de', 'del', 'en', 'la', 'las', 'el', 'los', 'y', 'e', 'para'};

/// Siglas y abreviaturas (clave = nombre del grupo normalizado).
const _aliases = <String, List<String>>{
  'tecnico/a en cuidados auxiliares de enfermeria': ['tcae'],
  'tecnico/a funcion administrativa': ['tfa', 'tfad'],
  'tecnico/a medio funcion administrativa': ['tmfa'],
  'tecnico/a especialista en mantenimiento de edificios e instalaciones industriales':
      ['tmei'],
  'tecnico/a especialista en radiodiagnostico': ['tec rx'],
  'tecnico/a especialista en laboratorio': ['tec laboratorio'],
  'tecnico/a en farmacia': ['tec farmacia'],
  'celador/a conductor/a': ['cel cond'],
};

/// Frases fijas de los carteles que no son categorías (dan falsos positivos).
const _noise = [
  'via administrativa',
  'contencioso administrativo',
  'servicio de salud',
  'area de salud',
];

/// Variantes de escritura de los carteles.
const _fixes = <String, String>{
  'venereologia': 'venerologia',
  'ap digestivo': 'aparato digestivo',
};

/// Categorías de carteles que aún no tienen grupo: nunca van a TODOS.
const _unmapped = ['maestro a industrial', 'jefe de equipo'];

/// Temas generales que van a todos.
const _strong = ['vih', 'sida', 'permisos', 'bolsa', 'carrera profesional', 'csif informa'];
const _weak = ['traslados', 'ope', 'oposicion', 'concurso', 'listados'];

bool _has(String hay, String k) => RegExp('(^| )$k( |\$)').hasMatch(hay);

String _prep(String text) {
  var t = ' ${termWords(text)} ';
  for (final n in _noise) {
    t = t.replaceAll(' $n ', '  ');
  }
  for (final e in _fixes.entries) {
    t = t.replaceAll(' ${e.key} ', ' ${e.value} ');
  }
  return t.replaceAll(RegExp(r' +'), ' ').trim();
}

List<String> _tokens(String phrase) => [
  for (final m in RegExp(r'[a-z0-9]+(?:/[a-z]+)?').allMatches(normalizeTerm(phrase)))
    if (!_connWords.contains(m.group(0)!)) m.group(0)!,
];

/// Una palabra del nombre, con sus variantes de género y abreviaturas.
String _tokenPattern(String t) {
  if (t == 'tec') return '(?:tec|tecnico a|tecnico|tecnica)';
  if (t == 'fea') {
    return '(?:fea|facultativo a especialista de area|facultativo especialista de area)';
  }
  final slash = t.indexOf('/');
  if (slash > 0) {
    final stem = t.substring(0, slash);
    if (stem.endsWith('o')) {
      return '${stem.substring(0, stem.length - 1)}(?:o a|o|a)';
    }
    return '$stem(?: a|a)?';
  }
  if (t.endsWith('o')) return '$t(?: a)?';
  return t;
}

class _Cand {
  _Cand(this.group, this.len, this.re);
  final Group group;
  final int len;
  final RegExp re;
}

/// Categorías reconocidas: nombre completo o sigla, primero las más largas,
/// tachando lo ya reconocido. Nunca puntúa por palabras sueltas.
List<Group> _matchCategories(String text, List<Group> groups) {
  var hay = text;
  final cands = <_Cand>[];
  for (final g in groups) {
    if (g.coversAll || g.legacy) continue;
    final phrases = <String>[g.name, ...?_aliases[normalizeTerm(g.name)]];
    for (final p in phrases) {
      final toks = _tokens(p);
      if (toks.isEmpty) continue;
      final body = toks.map(_tokenPattern).join('$_conn ');
      cands.add(_Cand(g, toks.join(' ').length, RegExp('(^| )($body)(?= |\$)')));
    }
  }
  cands.sort((a, b) => b.len.compareTo(a.len));
  final pos = <String, int>{};
  final byId = <String, Group>{};
  for (final c in cands) {
    hay = hay.replaceAllMapped(c.re, (m) {
      final start = m.start + m.group(1)!.length;
      final cur = pos[c.group.id];
      if (cur == null || start < cur) pos[c.group.id] = start;
      byId[c.group.id] = c.group;
      return m.group(1)! + '#' * m.group(2)!.length;
    });
  }
  final ids = pos.keys.toList()..sort((a, b) => pos[a]!.compareTo(pos[b]!));
  return [for (final id in ids) byId[id]!];
}

List<String> _collectives(String hay) {
  final levels = [
    for (final l in const ['a1', 'a2', 'c1', 'c2'])
      if (_has(hay, l)) l.toUpperCase(),
  ];
  final san = hay.contains('sanitari');
  final gys = hay.contains('gestion y servicios') || _has(hay, 'gys');
  final out = <String>[];
  for (final l in levels) {
    if (san) out.add('$l Sanitario');
    if (gys) out.add('$l GyS');
  }
  if (_has(hay, 'grupo e')) out.add('Grupo E');
  if (_has(hay, 'grupo a4')) out.add('Grupo A4');
  return out;
}

/// Una sola vez por canal de Telegram.
List<Group> _dedupe(List<Group> gs) {
  final seen = <String>{};
  return [
    for (final g in gs)
      if (g.telegramChatId.isEmpty || seen.add(g.telegramChatId)) g,
  ];
}

Group? _todos(List<Group> groups) {
  for (final g in groups) {
    if (g.coversAll && !g.legacy && normalizeTerm(g.name) == 'todos') return g;
  }
  return null;
}

/// Prioridad única: categorías > colectivo > general. Nunca dos niveles.
Proposal proposeFor(String text, List<Group> groups) {
  final hay = _prep(text);
  if (hay.isEmpty) {
    return const Proposal(ProposalKind.none, [], note: 'Sin texto');
  }
  final cats = _matchCategories(hay, groups);
  if (cats.isNotEmpty) {
    return Proposal(ProposalKind.categories, _dedupe(cats), safe: true);
  }
  final cols = _collectives(hay);
  if (cols.isNotEmpty) {
    final gs = [
      for (final g in groups)
        if (!g.coversAll && !g.legacy && cols.contains(sectionOf(g))) g,
    ];
    if (gs.isNotEmpty) {
      return Proposal(
        ProposalKind.colectivo,
        _dedupe(gs),
        safe: true,
        note: cols.join(', '),
      );
    }
  }
  final hasLevel = const ['a1', 'a2', 'c1', 'c2'].any((l) => _has(hay, l));
  if (hasLevel) {
    return const Proposal(
      ProposalKind.none,
      [],
      note: 'Colectivo sin aclarar (sanitario o gestion y servicios)',
    );
  }
  if (_unmapped.any((k) => hay.contains(k))) {
    return const Proposal(
      ProposalKind.none,
      [],
      note: 'Categoria sin grupo: elegir a mano',
    );
  }
  final strong = _strong.any((k) => _has(hay, k));
  final weak = _weak.any((k) => _has(hay, k));
  if (strong || weak) {
    final todos = _todos(groups);
    if (todos == null || todos.telegramChatId.isEmpty) {
      return const Proposal(
        ProposalKind.none,
        [],
        note: 'No hay grupo TODOS con canal',
      );
    }
    return Proposal(
      ProposalKind.general,
      [todos],
      safe: strong,
      note: strong ? 'General' : 'General dudoso: revisar',
    );
  }
  return const Proposal(ProposalKind.none, [], note: 'Sin coincidencia clara');
}

/// Compatibilidad: solo la lista de grupos propuestos.
List<Group> proposeGroups(String text, List<Group> groups) =>
    proposeFor(text, groups).groups;