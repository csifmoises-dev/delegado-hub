// lib/features/census/census_desaf.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'census_person.dart';
import 'census_proxy.dart';
import 'census_reader.dart';
import 'census_search.dart';
import 'census_source.dart';

/// Personas de la pestaña DESAFILIADOS del censo AGS Sur (solo lectura).
/// Incluye los dos grupos: desafiliados y afiliados de otra provincia.
final desafiliadosProvider = FutureProvider<List<CensusPerson>>((ref) async {
  final rows = await fetchDesafRowsProxy(censusSources.first.sheetId);
  if (rows.isEmpty) return [];
  final h = rows.indexWhere((r) => r.any((c) => foldText('$c') == 'dni'));
  if (h < 0) return [];
  return censusFromRows(rows);
});

/// Afiliado de otra provincia = MOTIVO BAJA empieza por OTRA PROVINCIA.
/// Vacío o DESAFILIADO = desafiliado.
bool esOtraProvincia(CensusPerson p) =>
    p.get(CensusKeys.bajaReason).trim().toUpperCase().startsWith('OTRA PROVINCIA');

/// Provincia guardada en el motivo ("OTRA PROVINCIA: MALAGA"), o vacío.
String provinciaDe(CensusPerson p) {
  final m = p.get(CensusKeys.bajaReason).trim();
  final i = m.indexOf(':');
  return i < 0 ? '' : m.substring(i + 1).trim();
}
