// lib/features/census/census_sort.dart
import 'census_person.dart';
import 'census_search.dart';

const sortFields = <(String, String)>[
  (CensusKeys.name, 'Orden alfabético'),
  (CensusKeys.center, 'Por centro'),
  (CensusKeys.category, 'Por categoría'),
  (CensusKeys.service, 'Por servicio'),
  (CensusKeys.link, 'Por vinculación'),
];

String sortLabel(String key) => sortFields.firstWhere((f) => f.$1 == key).$2;

/// Ordena por el campo elegido (vacíos al final) y, dentro, por nombre.
List<CensusPerson> sortPeople(List<CensusPerson> list, String key) {
  final keyed = [
    for (final p in list)
      (
        p,
        key == CensusKeys.name ? '' : foldText(p.get(key).trim()),
        foldText(p.name),
      ),
  ];
  keyed.sort((a, b) {
    if (key != CensusKeys.name) {
      if (a.$2.isEmpty != b.$2.isEmpty) return a.$2.isEmpty ? 1 : -1;
      final c = a.$2.compareTo(b.$2);
      if (c != 0) return c;
    }
    return a.$3.compareTo(b.$3);
  });
  return [for (final k in keyed) k.$1];
}