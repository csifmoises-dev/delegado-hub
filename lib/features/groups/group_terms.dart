// lib/features/groups/group_terms.dart
import 'group_model.dart';

/// Minúsculas y sin tildes, para comparar textos.
String normalizeTerm(String s) {
  const from = 'áàäâéèëêíìïîóòöôúùüûñ';
  const to = 'aaaaeeeeiiiioooouuuun';
  var r = s.toLowerCase().trim();
  for (var i = 0; i < from.length; i++) {
    r = r.replaceAll(from[i], to[i]);
  }
  return r.replaceAll(RegExp(r'\s+'), ' ');
}

/// Palabras demasiado genéricas para identificar un grupo por sí solas.
const _stopWords = {
  'hospital', 'centro', 'salud', 'tecnico', 'tecnica', 'personal',
  'grupo', 'para', 'sevilla', 'unidad', 'servicio', 'general',
};

/// Todas las palabras que identifican a un grupo en un cartel:
/// nombre + valores de categorías + etiquetas + sinónimos, enteros y
/// también palabra a palabra (mínimo 4 letras, sin palabras genéricas).
Set<String> termsOf(Group g) {
  final all = <String>[
    g.name,
    for (final values in g.criteria.values) ...values,
    ...g.tags,
    ...g.synonyms,
  ];
  final out = <String>{};
  for (final raw in all) {
    final t = normalizeTerm(raw);
    if (t.length >= 3) out.add(t);
    for (final w in t.split(RegExp(r'[^a-z0-9]+'))) {
      if (w.length >= 4 && !_stopWords.contains(w)) out.add(w);
    }
  }
  return out;
}
