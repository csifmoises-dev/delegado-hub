const _accents = {
  'á': 'a', 'à': 'a', 'ä': 'a', 'â': 'a',
  'é': 'e', 'è': 'e', 'ë': 'e', 'ê': 'e',
  'í': 'i', 'ì': 'i', 'ï': 'i', 'î': 'i',
  'ó': 'o', 'ò': 'o', 'ö': 'o', 'ô': 'o',
  'ú': 'u', 'ù': 'u', 'ü': 'u', 'û': 'u',
  'ñ': 'n',
};

const _aliases = {'h': 'hospital', 'hosp': 'hospital'};

String normalizeKey(String input) {
  final lower = input.toLowerCase();
  final sb = StringBuffer();
  for (final ch in lower.split('')) {
    sb.write(_accents[ch] ?? ch);
  }
  final cleaned = sb.toString().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
  final tokens = cleaned
      .split(' ')
      .where((t) => t.isNotEmpty)
      .map((t) => _aliases[t] ?? t);
  return tokens.join(' ');
}
