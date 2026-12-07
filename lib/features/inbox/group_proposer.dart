// lib/features/inbox/group_proposer.dart
import '../groups/group_model.dart';
import '../groups/group_terms.dart';

/// Grupos que se proponen para un cartel: los que tienen su nombre, ámbito,
/// centro o categoría escritos en el texto (palabra entera).
List<Group> proposeGroups(String text, List<Group> groups) {
  final hay = ' ${termWords(text)} ';
  return [
    for (final g in groups)
      if (termsOf(g).any((t) => hay.contains(' $t '))) g,
  ];
}