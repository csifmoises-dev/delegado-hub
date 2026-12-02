// lib/features/census/census_sheet_reader.dart
import 'package:googleapis/sheets/v4.dart';
import 'package:googleapis_auth/auth_io.dart';
import 'census_config.dart';

/// Lee la hoja y devuelve una lista de filas {cabecera: valor}.
Future<List<Map<String, String>>> readCensusRows(AuthClient client) async {
  final api = SheetsApi(client);
  final res = await api.spreadsheets.values.get(CensusConfig.sheetId, 'A:M');
  final rows = res.values ?? [];
  if (rows.isEmpty) return [];
  final headers = rows.first.map((e) => e.toString().trim()).toList();
  return [
    for (final r in rows.skip(1))
      {
        for (var i = 0; i < headers.length; i++)
          headers[i]: i < r.length ? r[i].toString() : '',
      },
  ];
}
