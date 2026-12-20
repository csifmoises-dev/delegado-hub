// lib/features/census/census_desaf.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'census_person.dart';
import 'census_proxy.dart';
import 'census_reader.dart';
import 'census_search.dart';
import 'census_source.dart';

/// Personas de la pestaña DESAFILIADOS del censo AGS Sur (solo lectura).
final desafiliadosProvider = FutureProvider<List<CensusPerson>>((ref) async {
  final rows = await fetchDesafRowsProxy(censusSources.first.sheetId);
  if (rows.isEmpty) return [];
  final h = rows.indexWhere((r) => r.any((c) => foldText('$c') == 'dni'));
  if (h < 0) return [];
  return censusFromRows(rows);
});