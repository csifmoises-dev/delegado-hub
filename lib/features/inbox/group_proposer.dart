// lib/features/inbox/group_proposer.dart
import '../groups/group_model.dart';
import '../groups/group_terms.dart';

String _clean(String s) =>
    ' ${normalizeTerm(s).replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim()} ';

/// Grupo -> palabras suyas que aparecen enteras en el texto.
Map<Group, List<String>> groupMatches(String text, List<Group> groups) {
  final t = _clean(text);
  final out = <Group, List<String>>{};
  for (final g in groups) {
    final hits = <String>[];
    for (final term in termsOf(g)) {
      final c = _clean(term);
      if (c.trim().isNotEmpty && t.contains(c)) hits.add(term);
    }
    if (hits.isNotEmpty) {
      hits.sort();
      out[g] = hits;
    }
  }
  return out;
}

List<Group> proposeGroups(String text, List<Group> groups) =>
    groupMatches(text, groups).keys.toList();

/// Texto corto para la tarjeta del pendiente.
String detectedLabel(String text, List<Group> groups) {
  final m = groupMatches(text, groups);
  if (m.isEmpty) return 'Detectado: ningún grupo. Márcalos a mano.';
  final parts = [
    for (final e in m.entries) '${e.key.name} (${e.value.take(4).join(", ")})',
  ];
  return 'Detectado: ${parts.join(" · ")}';
}