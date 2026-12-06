// lib/features/census/census_lists.dart
import 'census_proxy.dart';

/// Valores guardados en la pestaña LISTAS. Si falla, devuelve vacío.
Future<Map<String, List<String>>> loadSavedLists(String sheetId) async {
  try {
    return await fetchSavedListsProxy(sheetId);
  } catch (_) {
    return {};
  }
}

/// Une listas sin repetir (ignora mayúsculas) y ordena.
List<String> mergeOptions(List<String> a, List<String> b) {
  final seen = <String, String>{};
  for (final v in [...a, ...b]) {
    final t = v.trim();
    if (t.isNotEmpty) seen.putIfAbsent(t.toLowerCase(), () => t);
  }
  return seen.values.toList()
    ..sort((x, y) => x.toLowerCase().compareTo(y.toLowerCase()));
}
