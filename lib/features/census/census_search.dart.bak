import 'census_person.dart';

const _accents = {
  'á': 'a', 'à': 'a', 'ä': 'a', 'â': 'a',
  'é': 'e', 'è': 'e', 'ë': 'e', 'ê': 'e',
  'í': 'i', 'ì': 'i', 'ï': 'i', 'î': 'i',
  'ó': 'o', 'ò': 'o', 'ö': 'o', 'ô': 'o',
  'ú': 'u', 'ù': 'u', 'ü': 'u', 'û': 'u',
  'ñ': 'n',
};

String foldText(String s) {
  final b = StringBuffer();
  for (final c in s.toLowerCase().trim().split('')) {
    b.write(_accents[c] ?? c);
  }
  return b.toString();
}

List<CensusPerson> searchCensus(
  List<CensusPerson> all,
  String query, {
  int limit = 50,
}) {
  final tokens = foldText(query)
      .split(RegExp(r'[\s,]+'))
      .where((t) => t.isNotEmpty)
      .toList();
  if (tokens.isEmpty) return [];
  final found = all.where((p) {
    final hay = '${foldText(p.name)} ${foldText(p.dni)}';
    return tokens.every(hay.contains);
  });
  return found.take(limit).toList();
}
