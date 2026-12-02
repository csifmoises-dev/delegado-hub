const catLabels = 'labels';
const catCenter = 'center';
const catPosition = 'position';
const catContract = 'contract';

class NameMappings {
  NameMappings();

  factory NameMappings.fromJson(Map<String, dynamic> json) {
    final m = NameMappings();
    json.forEach((cat, list) {
      if (list is! List) return;
      final inner = m._map.putIfAbsent(cat, () => {});
      for (final e in list) {
        if (e is Map && e['from'] is String && e['to'] is String) {
          inner[e['from'] as String] = e['to'] as String;
        }
      }
    });
    return m;
  }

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

  Map<String, dynamic> toJson() => {
        for (final e in _map.entries)
          e.key: [
            for (final p in e.value.entries) {'from': p.key, 'to': p.value},
          ],
      };
}
