// lib/features/inbox/group_proposer.dart
import '../groups/group_model.dart';
import '../groups/group_terms.dart';

/// Palabras de enlace que pueden aparecer o faltar entre dos palabras del nombre.
const _conn = r'(?: (?:de|del|en|la|las|el|los|y|e|para))*';
const _connWords = {'de', 'del', 'en', 'la', 'las', 'el', 'los', 'y', 'e', 'para'};

/// Siglas habituales de los carteles (clave = nombre del grupo normalizado).
const _aliases = <String, List<String>>{
  'tecnico/a en cuidados auxiliares de enfermeria': ['tcae'],
  'tecnico/a funcion administrativa': ['tfa', 'tfad'],
  'tecnico/a medio funcion administrativa': ['tmfa'],
  'tecnico/a especialista en mantenimiento de edificios e instalaciones industriales':
      ['tmei'],
};

List<String> _tokens(String phrase) => [
  for (final m in RegExp(r'[a-z0-9]+(?:/[a-z]+)?').allMatches(normalizeTerm(phrase)))
    if (!_connWords.contains(m.group(0)!)) m.group(0)!,
];

/// Una palabra del nombre, con sus variantes de género ("enfermero/a",
/// "enfermero", "enfermera") y abreviaturas.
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

/// Grupos que se proponen para un cartel. Solo cuenta el nombre completo del
/// grupo (o una sigla), probando primero los más largos y quitando del texto
/// lo ya reconocido. Nunca puntúa por palabras sueltas.
/// Devuelve los grupos en el orden en que aparecen en el texto.
List<Group> proposeGroups(String text, List<Group> groups) {
  var hay = termWords(text);
  if (hay.isEmpty) return [];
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