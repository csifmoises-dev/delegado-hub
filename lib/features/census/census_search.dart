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
    return matchesQuery(p, query, tokens);
  });
  return found.take(limit).toList();
}

/// Solo dígitos del teléfono, sin prefijo +34.
String phoneDigits(String s) {
  var d = s.replaceAll(RegExp(r'\D'), '');
  if (d.length > 9 && d.startsWith('34')) d = d.substring(2);
  return d;
}

/// Coincide por nombre o DNI (todas las palabras) o por teléfono
/// (si lo escrito son solo números/espacios/guiones y hay 4 dígitos o más).
bool matchesQuery(CensusPerson p, String query, List<String> tokens) {
  final hay = '${foldText(p.name)} ${foldText(p.dni)}';
  if (tokens.every(hay.contains)) return true;
  if (RegExp(r'^[\d\s.\-+()]+$').hasMatch(query.trim())) {
    final q = phoneDigits(query);
    if (q.length >= 4) return phoneDigits(p.phone).contains(q);
  }
  return false;
}