// lib/features/groups/category_audit.dart
import '../census/census_person.dart';
import '../census/census_proxy.dart';
import '../census/census_search.dart';
import '../census/census_source.dart';
import 'group_model.dart';

String _k(String s) => foldText(s.trim());

bool _isCategoryKey(String key) => foldText(key).contains('categ');

/// Informe de solo lectura: categorías del censo, de los grupos y de los
/// desplegables. No modifica nada.
Future<String> buildCategoryAudit(
  List<CensusPerson> people,
  List<Group> groups,
) async {
  final active = people.where((p) => p.isActive).toList();
  final census = <String, String>{};
  final count = <String, int>{};
  var noCategory = 0;
  for (final p in active) {
    final cats = p.allCategories;
    if (cats.isEmpty) {
      noCategory++;
    }
    for (final c in cats) {
      final k = _k(c);
      census.putIfAbsent(k, () => c);
      count[k] = (count[k] ?? 0) + 1;
    }
  }
  final shown = <String, String>{};
  final used = <String, List<String>>{};
  for (final g in groups.where((g) => !g.legacy)) {
    for (final c in g.categories) {
      final k = _k(c);
      shown.putIfAbsent(k, () => c);
      (used[k] ??= []).add(g.name);
    }
  }

  final b = StringBuffer();
  b.writeln('=== INFORME DE CATEGORÍAS (solo lectura) ===');
  b.writeln(
    'Afiliados activos: ${active.length} · sin categoría: $noCategory · '
    'grupos: ${groups.length}',
  );

  final a = census.keys.toList()..sort();
  b.writeln('\n--- A) Categorías del censo (activos): ${a.length}');
  for (final k in a) {
    final g = used[k];
    b.writeln(
      '${census[k]} (${count[k]}) -> ${g == null ? "SIN GRUPO" : g.join(" | ")}',
    );
  }

  final extra = shown.keys.where((k) => !census.containsKey(k)).toList()
    ..sort();
  b.writeln(
    '\n--- B) Categorías de grupos que nadie tiene en el censo: ${extra.length}',
  );
  for (final k in extra) {
    b.writeln('${shown[k]} -> ${used[k]!.join(" | ")}');
  }

  b.writeln('\n--- C) Desplegables del censo');
  try {
    final lists = await fetchListsProxy(censusSources.first.sheetId);
    for (final e in lists.entries) {
      b.writeln('${e.key}: ${e.value.length} valores');
      if (!_isCategoryKey(e.key)) {
        continue;
      }
      final inList = {for (final v in e.value) _k(v): v};
      final notInList = census.keys
          .where((k) => !inList.containsKey(k))
          .toList()
        ..sort();
      final unused = inList.keys
          .where((k) => !census.containsKey(k))
          .toList()
        ..sort();
      b.writeln(
        '  Usadas en el censo pero NO en la lista (${notInList.length}): '
        '${notInList.map((k) => census[k]).join(" | ")}',
      );
      b.writeln(
        '  En la lista pero nadie las usa (${unused.length}): '
        '${unused.map((k) => inList[k]).join(" | ")}',
      );
    }
  } catch (e) {
    b.writeln('No se pudieron leer las listas: $e');
  }
  return b.toString();
}