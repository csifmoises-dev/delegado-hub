Map<String, int> countValues(Iterable<String?> values) {
  final counts = <String, int>{};
  for (final v in values) {
    if (v == null || v.isEmpty) continue;
    counts[v] = (counts[v] ?? 0) + 1;
  }
  final entries = counts.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  return {for (final e in entries) e.key: e.value};
}
