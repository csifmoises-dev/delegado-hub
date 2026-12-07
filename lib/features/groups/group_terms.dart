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

/// Palabras sueltas, sin tildes ni signos, separadas por un espacio.
String termWords(String s) =>
    normalizeTerm(s).replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();

/// Palabras demasiado genéricas para identificar un grupo por sí solas.
const _stopWords = {
  'hospital', 'centro', 'salud', 'tecnico', 'tecnica', 'personal',
  'grupo', 'para', 'sevilla', 'unidad', 'servicio', 'general',
  'todos', 'todas',
};

/// Lo que identifica a un grupo en un cartel: su nombre, ámbito, centros y
/// categorías, enteros y palabra a palabra (mínimo 4 letras, sin genéricas).
/// El grupo que incluye a todos no se propone nunca por el texto.
Set<String> termsOf(Group g) {
  if (g.coversAll || g.legacy) return {};
  final all = <String>[g.name, ...g.areas, ...g.centers, ...g.categories];
  final out = <String>{};
  for (final raw in all) {
    final t = termWords(raw);
    if (t.length >= 3) out.add(t);
    for (final w in t.split(' ')) {
      if (w.length >= 4 && !_stopWords.contains(w)) out.add(w);
    }
  }
  return out;
}