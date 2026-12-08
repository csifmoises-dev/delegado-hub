// lib/features/groups/auto_groups.dart
import '../census/census_person.dart';
import 'desired_groups.dart';
import 'group_members.dart';
import 'group_model.dart';
import 'group_terms.dart';

String _k(String s) => normalizeTerm(s);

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

/// Grupos que faltan: Todos, Hospitalaria, Primaria y los de desiredGroups.
/// Los grupos por vinculación (Desempleados...) se crean a mano.
List<Group> missingGroups(List<CensusPerson> people, List<Group> existing) {
  final out = <Group>[];
  if (!_exists(existing, 'Todos')) {
    out.add(const Group(id: '', name: 'Todos'));
  }
  for (final a in groupAreas) {
    if (!_exists(existing, a, areas: [a])) {
      out.add(Group(id: '', name: a, areas: [a]));
    }
  }
  desiredGroups.forEach((name, cats) {
    final categories = cats.isEmpty ? [name] : cats;
    if (!_exists(existing, name, categories: categories)) {
      out.add(Group(id: '', name: name, categories: categories));
    }
  });
  return out;
}