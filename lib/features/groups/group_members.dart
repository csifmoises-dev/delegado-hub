// lib/features/groups/group_members.dart
import '../census/census_person.dart';
import '../census/census_search.dart';
import 'group_model.dart';

const areaHospital = 'Hospitalaria';
const areaPrimary = 'Primaria';
const groupAreas = [areaHospital, areaPrimary];

String _k(String s) => foldText(s.trim());

/// Ámbito de un centro: Hospitalaria, Primaria o '' (desempleados, externos...).
String areaOfCenter(String center) {
  final c = _k(center).toLowerCase();
  if (c.startsWith('c.s.')) return areaPrimary;
  const hospital = ['h.', 'hare', 'c.p.e.', 'c.e.', 'c.a.r.e.'];
  if (hospital.any(c.startsWith)) return areaHospital;
  return '';
}

/// Una persona activa pertenece al grupo si cumple todo lo marcado: ámbito,
/// centro, vinculación y alguna categoría (principal o secundaria).
/// Lo vacío no filtra.
bool belongsTo(Group g, CensusPerson p) {
  if (g.legacy || !p.isActive) return false;
  final center = p.get(CensusKeys.center);
  if (g.areas.isNotEmpty && !g.areas.contains(areaOfCenter(center))) {
    return false;
  }
  if (g.centers.isNotEmpty) {
    final c = _k(center);
    if (!g.centers.any((x) => _k(x) == c)) return false;
  }
  if (g.links.isNotEmpty) {
    final l = _k(p.get(CensusKeys.link));
    if (!g.links.any((x) => _k(x) == l)) return false;
  }
  if (g.categories.isNotEmpty) {
    final mine = p.allCategories.map(_k).toSet();
    if (!g.categories.any((x) => mine.contains(_k(x)))) return false;
  }
  return true;
}

List<CensusPerson> membersOf(Group g, List<CensusPerson> people) => [
  for (final p in people)
    if (belongsTo(g, p)) p,
];
