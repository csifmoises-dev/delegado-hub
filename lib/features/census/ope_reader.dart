// lib/features/census/ope_reader.dart
import 'dart:typed_data';

import 'package:spreadsheet_decoder/spreadsheet_decoder.dart';

import 'census_search.dart';
import 'traslados_matcher.dart';

/// Centros del listado de OPE que no se han reconocido (nombre -> filas).
final opeSinReconocer = <String, int>{};

const _agsSur = [
  'valme', 'tomillar', 'utrera', 'lebrija', 'moron',
  'sevilla sur', 'sur de sevilla',
];
const _sevilla = ['sevilla', 'rocio', 'macarena', 'osuna', 'aljarafe'];
const _otras = [
  'almeria', 'poniente', 'torrecardenas', 'inmaculada', 'cadiz',
  'puerta del mar', 'puerto real', 'la linea', 'punta de europa', 'jerez',
  'algeciras', 'gibraltar', 'cordoba', 'reina sofia', 'infanta margarita',
  'pedroches', 'granada', 'virgen de las nieves', 'san cecilio', 'santa ana',
  'baza', 'huelva', 'juan ramon jimenez', 'infanta elena', 'riotinto', 'jaen',
  'alto guadalquivir', 'san juan de la cruz', 'san agustin', 'malaga',
  'costa del sol', 'virgen de la victoria', 'serrania', 'ronda', 'axarquia',
  'antequera',
];

/// Código equivalente al de traslados: solo importa si es AGS Sur, otro
/// centro de Sevilla u otra provincia. null = no reconocido.
String? opeCodigo(String centro) {
  final c = foldText(centro).replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
  if (_agsSur.any(c.contains)) {
    return c.contains('apoyo') ? '8218' : '8925';
  }
  if (_sevilla.any(c.contains)) return '8000';
  if (_otras.any(c.contains)) return '0000';
  return null;
}

List<TrasladoRow> readOpe(Uint8List bytes) {
  final dec = SpreadsheetDecoder.decodeBytes(bytes);
  final out = <TrasladoRow>[];
  final seen = <String>{};
  for (final e in dec.tables.entries) {
    final rows = e.value.rows;
    var hi = -1;
    for (var k = 0; k < rows.length && k < 10; k++) {
      final h = [for (final c in rows[k]) foldText('${c ?? ''}')];
      if (h.any((x) => x.contains('dni')) &&
          h.any((x) => x.contains('candidato')) &&
          h.any((x) => x.contains('centro'))) {
        hi = k;
        break;
      }
    }
    if (hi < 0) continue;
    final head = [for (final c in rows[hi]) foldText('${c ?? ''}')];
    final iDni = head.indexWhere((h) => h.contains('dni'));
    final iName = head.indexWhere((h) => h.contains('candidato'));
    final iCen = head.indexWhere((h) => h.contains('centro'));
    for (final r in rows.skip(hi + 1)) {
      String at(int i) => i < r.length ? '${r[i] ?? ''}'.trim() : '';
      if (at(iDni).isEmpty && at(iName).isEmpty) continue;
      final w = dniWindow(at(iDni));
      final name = at(iName)
          .replaceAll(RegExp(r'M\.?ª\.?'), 'MARIA ')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      final centro = at(iCen);
      if (w == null || name.isEmpty || centro.isEmpty) {
        trasladosSkipped++;
        continue;
      }
      final code = opeCodigo(centro);
      if (code == null) {
        opeSinReconocer[centro] = (opeSinReconocer[centro] ?? 0) + 1;
        continue;
      }
      if (!seen.add('${w.off}:${w.d4}:${foldText(name)}:$centro')) continue;
      out.add(
        TrasladoRow(
          sheet: e.key,
          dni4: w.d4,
          off: w.off,
          name: name,
          code: code,
          destName: centro,
        ),
      );
    }
  }
  return out;
}
