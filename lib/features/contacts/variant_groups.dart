import 'name_normalizer.dart';

class VariantGroup {
  const VariantGroup({required this.suggested, required this.variants});

  final String suggested;
  final Map<String, int> variants;
}

List<VariantGroup> findVariantGroups(Map<String, int> counts) {
  final byKey = <String, Map<String, int>>{};
  counts.forEach((value, n) {
    final key = normalizeKey(value);
    (byKey[key] ??= {})[value] = n;
  });
  final groups = <VariantGroup>[];
  for (final variants in byKey.values) {
    if (variants.length < 2) continue;
    final sorted = variants.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    groups.add(VariantGroup(
      suggested: sorted.first.key,
      variants: {for (final e in sorted) e.key: e.value},
    ));
  }
  return groups;
}
