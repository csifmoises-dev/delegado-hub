// lib/features/census/census_filters.dart
import 'census_person.dart';
import 'census_search.dart';

const filterFields = <(String, String)>[
  (CensusKeys.category, 'Categoría'),
  (CensusKeys.link, 'Vinculación'),
  (CensusKeys.center, 'Centro'),
  (CensusKeys.service, 'Servicio'),
  (CensusKeys.status, 'Estado'),
];

typedef CensusFilters = Map<String, Set<String>>;

bool hasActiveFilters(CensusFilters f) => f.values.any((s) => s.isNotEmpty);

String filterValueOf(CensusPerson p, String key) {
  if (key == CensusKeys.status) return p.isActive ? 'ACTIVO' : 'BAJA';
  return p.get(key).trim();
}

List<CensusPerson> applyFilters(
  List<CensusPerson> all,
  String query,
  CensusFilters filters,
) {
  final tokens = foldText(query)
      .split(RegExp(r'[\s,]+'))
      .where((t) => t.isNotEmpty)
      .toList();
  return all.where((p) {
    for (final e in filters.entries) {
      if (e.value.isEmpty) continue;
      if (!e.value.contains(filterValueOf(p, e.key))) return false;
    }
    if (tokens.isEmpty) return true;
    final hay = '${foldText(p.name)} ${foldText(p.dni)}';
    return tokens.every(hay.contains);
  }).toList();
}