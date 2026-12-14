// lib/features/inbox/group_proposer.dart
import '../groups/group_model.dart';
import '../groups/group_sections.dart';
import '../groups/group_terms.dart';

enum ProposalKind { categories, colectivo, general, none }

/// Resultado de leer un cartel. [safe] = se puede enviar sin revisar.
class Proposal {
  const Proposal(
    this.kind,
    this.groups, {
    this.safe = false,
    this.note = '',
    this.doubts = const [],
  });

  final ProposalKind kind;
  final List<Group> groups;
  final bool safe;
  final String note;

  /// Palabras de categoría que quedaron sin reconocer en el texto.
  final List<String> doubts;
}

/// Palabras de enlace que pueden aparecer o faltar entre dos palabras del nombre.
const _conn = r'(?: (?:de|del|en|la|las|el|los|y|e|para))*';
const _connWords = {'de', 'del', 'en', 'la', 'las', 'el', 'los', 'y', 'e', 'para'};

/// Plural opcional.
const _pl = r'(?:e?s)?';

/// Siglas y abreviaturas (clave = nombre del grupo normalizado).
const _aliases = <String, List<String>>{
  'tecnico/a en cuidados auxiliares de enfermeria': [
    'tcae',
    'auxiliar de enfermeria',
    'aux enfermeria',
  ],
  'tecnico/a funcion administrativa': ['tfa', 'tfad'],
  'tecnico/a medio funcion administrativa': ['tmfa'],
  'tecnico/a especialista en mantenimiento de edificios e instalaciones industriales':
      ['tmei', 'tmii'],
  'tecnico/a especialista en radiodiagnostico': ['tec rx', 'tec radiodiagnostico'],
  'tecnico/a especialista en laboratorio': ['tec laboratorio'],
  'tecnico/a especialista en anatomia patologica': ['tec anatomia patologica'],
  'tecnico/a especialista en documentacion sanitaria': [
    'tec documentacion sanitaria',
    'tec documentacion',
  ],
  'tecnico/a especialista en medicina nuclear': ['tec medicina nuclear'],
  'tecnico/a especialista en radioterapia': ['tec radioterapia'],
  'tecnico/a especialista dietetica y nutricion': ['tec dietetica nutricion'],
  'tecnico/a en farmacia': ['tec farmacia'],
  'tecnico/a especialista en informatica': ['tec informatica', 'tei'],
  'tecnico/a superior en alojamiento': ['tec alojamiento'],
  'tecnico/a especialista en electromedicina': ['tec electromedicina'],
  'tecnico/a de promocion en donacion de sangre': ['tec promocion donacion sangre'],
  'tecnico/a gestion documental, biblioteca y archivo': [
    'tecnico/a gestion documental',
  ],
  'tecnico/a intermedio/a en prevencion de riesgos laborales': [
    'tecnico/a intermedio/a prl',
  ],
  'tecnico/a superior en prevencion de riesgos laborales-ergonomia y psicosociologia aplicada':
      ['tecnico/a superior prl ergonomia psicosociologia aplicada'],
  'tecnico/a superior en prevencion de riesgos laborales-higiene industrial': [
    'tecnico/a superior prl higiene industrial',
  ],
  'tecnico/a superior en prevencion de riesgos laborales-seguridad en el trabajo': [
    'tecnico/a superior prl seguridad en el trabajo',
  ],
  'celador/a conductor/a': ['cel cond'],
  'auxiliar administrativo/a': ['aux administrativo/a'],
  'personal de oficio costurero/a': ['costurero/a'],
  'personal de oficio peluquero/a': ['peluquero/a'],
  'personal lavanderia - planchado': ['lavanderia planchado'],
  'enfermero/a especialista en enfermeria del trabajo': [
    'enfermero/a especialista del trabajo',
    'enfermero/a del trabajo',
  ],
  'enfermero/a especialista en enfermeria de salud mental': [
    'enfermero/a especialista salud mental',
    'enfermero/a salud mental',
  ],
  'enfermero/a especialista en enfermeria obstetrico-ginecologica (matron/a)': [
    'enfermero/a especialista obstetrico ginecologica',
    'matron/a',
  ],
  'enfermero/a especialista en enfermeria familiar y comunitaria': [
    'enfermero/a especialista familiar comunitaria',
    'enfermero/a familiar comunitaria',
  ],
  'enfermero/a especialista en enfermeria pediatrica': [
    'enfermero/a especialista pediatrica',
  ],
  'medico/a del trabajo': ['medicina del trabajo'],
  'odonto-estomatologo/a de atencion primaria': [
    'odontoestomatologo/a atencion primaria',
    'odontologo/a atencion primaria',
  ],
};

/// Frases fijas de los carteles que no son categorías (dan falsos positivos).
const _noise = [
  'via administrativa',
  'contencioso administrativo',
  'servicio de salud',
  'area de salud',
  'error administrativo',
  'errores administrativos',
  'procedimiento administrativo',
  'acto administrativo',
  'actos administrativos',
  'recurso administrativo',
  'silencio administrativo',
  'resolucion administrativa',
];

/// Variantes de escritura de los carteles.
const _fixes = <String, String>{
  'venereologia': 'venerologia',
  'ap digestivo': 'aparato digestivo',
};

/// Categorías de carteles que aún no tienen grupo: nunca van a TODOS.
const _unmapped = ['maestro a industrial', 'jefe de equipo'];

/// Palabras de categoría: si sobran tras reconocer, la propuesta es dudosa.
/// Nunca puntúan para proponer; solo avisan de que falta algo por entender.
const _doubtWords = [
  'tecnico', 'tecnica', 'tecnicos', 'tecnicas', 'especialista', 'especialistas',
  'enfermero', 'enfermera', 'enfermeros', 'enfermeras', 'medico', 'medica',
  'medicos', 'facultativo', 'facultativa', 'fea', 'auxiliar', 'auxiliares',
  'celador', 'celadora', 'ingeniero', 'ingeniera', 'administrativo',
  'administrativa',
];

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
  t = ' ${t.replaceAll(RegExp(r' +'), ' ').trim()} ';
  // OCR: "A1" leido como "A!" / "Al" / "Ai" delante de "y A2/C1/C2".
  t = t.replaceAllMapped(
    RegExp(r' (?:a|al|ai) y (a2|c1|c2) '),
    (m) => ' a1 y ${m[1]} ',
  );
  return t.trim();
}

List<String> _tokens(String phrase) => [
  for (final m in RegExp(r'[a-z0-9]+(?:/[a-z]+)?').allMatches(normalizeTerm(phrase)))
    if (!_connWords.contains(m.group(0)!)) m.group(0)!,
];

/// Una palabra del nombre, con variantes de género, plural y abreviaturas.
String _tokenPattern(String t) {
  if (t == 'tec') {
    return '(?:tec|tecnic(?:o a|ola|o|a)$_pl(?: as)?)';
  }
  if (t == 'fea') {
    return '(?:fea|facultativo a especialista de area|facultativo especialista de area)$_pl';
  }
  if (t == 'monitor') return 'monitor(?: a|a|la)?$_pl';
  final slash = t.indexOf('/');
  if (slash > 0) {
    final stem = t.substring(0, slash);
    if (stem.endsWith('o')) {
      return '${stem.substring(0, stem.length - 1)}(?:o a|ola|o|a)$_pl(?: as)?';
    }
    return '$stem(?: a|a|la)?$_pl(?: as)?';
  }
  if (t.endsWith('o')) return '$t(?: a)?$_pl';
  return '$t$_pl';
}

class _Cand {
  _Cand(this.group, this.len, this.re);
  final Group group;
  final int len;
  final RegExp re;
}

typedef _Found = ({List<Group> groups, String rest});

/// Categorías reconocidas: nombre completo o alias, primero las más largas,
/// tachando lo ya reconocido. Devuelve también el texto que queda sin tachar.
_Found _matchCategories(String text, List<Group> groups) {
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
  return (groups: [for (final id in ids) byId[id]!], rest: hay);
}

List<String> _doubtsIn(String rest, String hay) => [
  for (final w in _doubtWords)
    if (_has(rest, w)) w,
  for (final k in _unmapped)
    if (hay.contains(k)) k,
];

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

/// Todas las categorías con canal de Telegram (aviso general), sin repetir canal.
List<Group> _allCategories(List<Group> groups) => _dedupe([
  for (final g in groups)
    if (!g.coversAll && !g.legacy && g.telegramChatId.isNotEmpty) g,
]);
String _doubtNote(List<String> d) =>
    d.isEmpty ? '' : 'Sin reconocer: ${d.join(", ")}';

/// Prioridad única: categorías > colectivo > general. Nunca dos niveles.
/// [Proposal.safe] solo es true si no queda nada sin entender.
Proposal proposeFor(String text, List<Group> groups) {
  final hay = _prep(text);
  if (hay.isEmpty) {
    return const Proposal(ProposalKind.none, [], note: 'Sin texto');
  }
  final found = _matchCategories(hay, groups);
  final doubts = _doubtsIn(found.rest, hay);
  if (found.groups.isNotEmpty) {
    return Proposal(
      ProposalKind.categories,
      _dedupe(found.groups),
      safe: true,
      doubts: doubts,
      note: _doubtNote(doubts),
    );
  }
  final cols = _collectives(hay);
  if (cols.isNotEmpty) {
    final gs = [
      for (final g in groups)
        if (!g.coversAll && !g.legacy && cols.contains(sectionOf(g))) g,
    ];
    if (gs.isNotEmpty) {
      // "x y A2" con un solo nivel reconocido: el otro nivel se leyo mal.
      final nLv = const ['a1', 'a2', 'c1', 'c2'].where((l) => _has(hay, l)).length;
      final dangling =
          nLv < 2 && RegExp(r'(^| )y (a1|a2|c1|c2)( |$)').hasMatch(hay);
      return Proposal(
        ProposalKind.colectivo,
        _dedupe(gs),
        safe: doubts.isEmpty && !dangling,
        doubts: doubts,
        note: dangling
            ? 'Colectivo mal leido (falta un nivel): revisar'
            : doubts.isEmpty
            ? cols.join(', ')
            : _doubtNote(doubts),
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
  if (strong) {
    final all = _allCategories(groups);
    if (all.isEmpty) {
      return const Proposal(
        ProposalKind.none,
        [],
        note: 'No hay grupos con canal',
      );
    }
    return Proposal(
      ProposalKind.general,
      all,
      safe: doubts.isEmpty,
      doubts: doubts,
      note: doubts.isEmpty
          ? 'Aviso general: todas las categorias'
          : _doubtNote(doubts),
    );
  }
  if (weak) {
    return const Proposal(
      ProposalKind.none,
      [],
      note: 'Tema general dudoso (traslados, concurso, OPE): elegir a mano',
    );
  }  return const Proposal(ProposalKind.none, [], note: 'Sin coincidencia clara');
}

/// Compatibilidad: solo los grupos de una propuesta SEGURA.
/// Si hay dudas devuelve vacío: nada se preselecciona a ciegas.
List<Group> proposeGroups(String text, List<Group> groups) {
  final p = proposeFor(text, groups);
  return p.safe ? p.groups : const [];
}