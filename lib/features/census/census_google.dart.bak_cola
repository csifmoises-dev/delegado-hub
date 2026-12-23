// lib/features/census/census_google.dart
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:googleapis/sheets/v4.dart';
import 'package:googleapis_auth/googleapis_auth.dart';

import 'census_person.dart';
import 'census_proxy.dart';
import 'census_search.dart';
import 'google_client.dart';

export 'google_client.dart' show hasGoogleSession, signOutGoogle;

Future<T> _withClient<T>(
  Future<T> Function(AuthClient) job, {
  bool resetOnError = true,
}) async {
  Future<T> once() async {
    final c = await googleClient();
    try {
      return await job(c);
    } finally {
      c.close();
    }
  }

  try {
    return await once();
  } on StateError {
    rethrow;
  } catch (e) {
    final authFailed =
        e is AccessDeniedException ||
        '$e'.contains('invalid_grant') ||
        '$e'.contains('unauthorized_client');
    if (!authFailed || !resetOnError || !await hasGoogleSession()) rethrow;
    await signOutGoogle();
    return once();
  }
}

Future<List<List<Object?>>> fetchCensusRows(
  String sheetId, {
  bool background = false,
}) async {
  Object? scriptError;
  try {
    return await fetchRowsProxy(sheetId);
  } catch (e) {
    if (kIsWeb) rethrow;
    scriptError = e;
  }
  try {
    return await _withClient((c) async {
      final r = await SheetsApi(c).spreadsheets.values.get(sheetId, 'A:Z');
      return r.values ?? [];
    }, resetOnError: !background);
  } catch (e) {
    throw StateError('Script: $scriptError\nGoogle directo: $e');
  }
}

Future<void> _writeDirect(String sheetId, Map<String, String> cells) {
  return _withClient((c) async {
    await SheetsApi(c).spreadsheets.values.batchUpdate(
      BatchUpdateValuesRequest(
        valueInputOption: 'RAW',
        data: [
          for (final e in cells.entries)
            ValueRange(
              range: e.key,
              values: [
                [e.value],
              ],
            ),
        ],
      ),
      sheetId,
    );
  });
}

/// Guarda la ficha y devuelve los avisos (duplicados, bajas, fallos de contactos).
Future<List<String>> saveCensusRow(
  String sheetId,
  CensusPerson p,
  Map<String, String> changes,
) async {
  final rows = await fetchCensusRows(sheetId);
  final h = rows.indexWhere((r) => r.any((x) => foldText('$x') == 'dni'));
  if (h < 0) throw StateError('No encuentro la cabecera del censo');
  final cols = <String, int>{};
  for (var j = 0; j < rows[h].length; j++) {
    cols[foldText('${rows[h][j]}').toUpperCase()] = j;
  }
  final dniCol = cols[CensusKeys.dni] ?? 0;
  String dniAt(int i) => i < rows.length && dniCol < rows[i].length
      ? '${rows[i][dniCol]}'.trim()
      : '';
  var target = (p.row > h && dniAt(p.row) == p.dni) ? p.row : -1;
  if (target < 0 && p.dni.isNotEmpty) {
    for (var i = h + 1; i < rows.length; i++) {
      if (dniAt(i) == p.dni) {
        target = i;
        break;
      }
    }
  }
  if (target < 0) {
    throw StateError('No encuentro a esta persona en la hoja. Recarga.');
  }
  final cells = <String, String>{};
  changes.forEach((key, value) {
    final j = cols[key];
    if (j == null) return;
    cells['${String.fromCharCode(65 + j)}${target + 1}'] = value;
  });
  if (cells.isEmpty) throw StateError('Las columnas no existen en la hoja');

  try {
    return await writeCellsProxy(sheetId, cells);
  } catch (_) {
    if (kIsWeb) rethrow;
  }
  await _writeDirect(sheetId, cells);
  return const [
    'Guardado, pero NO se ha pasado a contactos (no hay conexión con el script).',
  ];
}
