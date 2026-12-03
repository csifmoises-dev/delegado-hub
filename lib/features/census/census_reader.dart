import 'dart:typed_data';

import 'package:spreadsheet_decoder/spreadsheet_decoder.dart';

import 'census_person.dart';
import 'census_search.dart';

String _cell(dynamic v) {
  if (v == null) return '';
  if (v is double && v == v.truncateToDouble()) return v.toInt().toString();
  return v.toString().trim();
}

List<CensusPerson> readCensus(Uint8List bytes) {
  final decoder = SpreadsheetDecoder.decodeBytes(bytes);
  return censusFromRows(decoder.tables.values.first.rows);
}

List<CensusPerson> censusFromRows(List<List<dynamic>> rows) {
  final h = rows.indexWhere(
    (r) => r.any((c) => c != null && foldText('$c') == 'dni'),
  );
  if (h < 0) throw const FormatException('No encuentro la columna DNI');
  final headers = [
    for (final c in rows[h]) foldText(_cell(c)).toUpperCase(),
  ];
  final out = <CensusPerson>[];
  for (var i = h + 1; i < rows.length; i++) {
    final values = <String, String>{};
    for (var j = 0; j < headers.length && j < rows[i].length; j++) {
      if (headers[j].isEmpty) continue;
      values[headers[j]] = _cell(rows[i][j]);
    }
    final noDni = (values[CensusKeys.dni] ?? '').isEmpty;
    final noName = (values[CensusKeys.name] ?? '').isEmpty;
    if (noDni && noName) continue;
    out.add(CensusPerson(row: i, values: values));
  }
  return out;
}
