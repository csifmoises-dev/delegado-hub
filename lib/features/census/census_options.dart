import 'census_person.dart';

List<String> optionsFor(List<CensusPerson> all, String key) {
  final set = <String>{};
  for (final p in all) {
    final v = p.get(key).trim();
    if (v.isNotEmpty) set.add(v);
  }
  final list = set.toList()
    ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  return list;
}
