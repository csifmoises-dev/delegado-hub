const catLabels = 'labels';
const catCenter = 'center';
const catPosition = 'position';
const catContract = 'contract';

class NameMappings {
  final Map<String, Map<String, String>> _map = {};

  void add(String category, Iterable<String> from, String to) {
    final m = _map.putIfAbsent(category, () => {});
    for (final e in m.entries.toList()) {
      if (from.contains(e.value)) m[e.key] = to;
    }
    for (final f in from) {
      if (f != to) m[f] = to;
    }
  }

  String apply(String category, String value) =>
      _map[category]?[value] ?? value;

  int get total => _map.values.fold(0, (a, m) => a + m.length);
}
