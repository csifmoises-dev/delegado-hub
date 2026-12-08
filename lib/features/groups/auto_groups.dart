// lib/features/groups/auto_groups.dart
import '../census/census_person.dart';
import 'desired_groups.dart';
import 'group_model.dart';
import 'group_terms.dart';

String _k(String s) => normalizeTerm(s);

bool _sameSet(List<String> a, List<String> b) {
  final x = a.map(_k).toSet();
  final y = b.map(_k).toSet();
  return x.length == y.length && x.containsAll(y);
}

/// Ya existe un grupo con el mismo nombre o con exactamente las mismas categorías.
bool _exists(List<Group> existing, String name, List<String> categories) =>
    existing.any(
      (g) =>
          _k(g.name) == _k(name) ||
          (!g.legacy &&
              g.areas.isEmpty &&
              g.centers.isEmpty &&
              g.links.isEmpty &&
              _sameSet(g.categories, categories)),
    );

/// Grupos que faltan: solo los de desiredGroups (uno por categoría).
List<Group> missingGroups(List<CensusPerson> people, List<Group> existing) {
  final out = <Group>[];
  desiredGroups.forEach((name, cats) {
    final categories = cats.isEmpty ? [name] : cats;
    if (!_exists(existing, name, categories)) {
      out.add(Group(id: '', name: name, categories: categories));
    }
  });
  return out;
}