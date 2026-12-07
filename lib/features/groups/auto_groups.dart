// lib/features/groups/auto_groups.dart
import '../census/census_person.dart';
import 'group_members.dart';
import 'group_model.dart';
import 'group_terms.dart';

const _skip = {'desconocido'};

String _k(String s) => normalizeTerm(s);

/// Valores distintos (ignora vacíos, DESCONOCIDO y mayúsculas), ordenados.
List<String> _distinct(Iterable<String> values) {
  final seen = <String, String>{};
  for (final v in values) {
    final t = v.trim();
    if (t.isEmpty || _skip.contains(_k(t))) continue;
    seen.putIfAbsent(_k(t), () => t);
  }
  return seen.values.toList()
    ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
}

bool _sameSet(List<String> a, List<String> b) {
  final x = a.map(_k).toSet();
  final y = b.map(_k).toSet();
  return x.length == y.length && x.containsAll(y);
}

/// Ya existe un grupo con el mismo nombre o con exactamente los mismos criterios.
bool _exists(
  List<Group> existing,
  String name, {
  List<String> areas = const [],
  List<String> centers = const [],
  List<String> categories = const [],
  List<String> links = const [],
}) => existing.any(
  (g) =>
      _k(g.name) == _k(name) ||
      (!g.legacy &&
          _sameSet(g.areas, areas) &&
          _sameSet(g.centers, centers) &&
          _sameSet(g.categories, categories) &&
          _sameSet(g.links, links)),
);

/// Grupos que faltan: Todos, Hospitalaria, Primaria y uno por cada categoría
/// (principal o secundaria) con algún afiliado activo. Los grupos por
/// vinculación (Desempleados...) se crean a mano.
List<Group> missingGroups(List<CensusPerson> people, List<Group> existing) {
  final active = [
    for (final p in people)
      if (p.isActive) p,
  ];
  final out = <Group>[];
  if (!_exists(existing, 'Todos')) {
    out.add(const Group(id: '', name: 'Todos'));
  }
  for (final a in groupAreas) {
    if (!_exists(existing, a, areas: [a])) {
      out.add(Group(id: '', name: a, areas: [a]));
    }
  }
  for (final c in _distinct(active.expand((p) => p.allCategories))) {
    if (!_exists(existing, c, categories: [c])) {
      out.add(Group(id: '', name: c, categories: [c]));
    }
  }
  return out;
}
