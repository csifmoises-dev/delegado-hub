// lib/features/census/traslados_matcher.dart
import 'dart:typed_data';

import 'package:spreadsheet_decoder/spreadsheet_decoder.dart';

import 'census_person.dart';
import 'census_search.dart';
import 'traslados_destinos.dart';
import 'name_match.dart';
export 'name_match.dart' show nameMatch, nameTokens, nameLevel, nameWords, NameLevel, nameMatchSinComa;

/// Filas del listado que no se pudieron leer (se acumula entre archivos).
int trasladosSkipped = 0;

class TrasladoRow {
  const TrasladoRow({
    required this.sheet,
    required this.dni4,
    required this.name,
    required this.code,
    required this.destName,
    this.off = 3,
  });

  final String sheet;
  final String dni4;
  final String name;
  final String code;
  final String destName;

  /// Posicion (0-8) donde empiezan los 4 digitos visibles del documento.
  final int off;
}

enum TrasladoKind {
  agsASevilla,
  agsAProvincia,
  provAAgs,
  provASevilla,
  provAProvincia,
  desempleadoAgs,
  yaEnAgs,
}

String kindLabel(TrasladoKind k) => switch (k) {
  TrasladoKind.agsASevilla => 'AGS Sur → otro centro de Sevilla',
  TrasladoKind.agsAProvincia => 'AGS Sur → otra provincia',
  TrasladoKind.provAAgs => 'Provincial → AGS Sur (alta)',
  TrasladoKind.provASevilla => 'Provincial → otro centro de Sevilla',
  TrasladoKind.provAProvincia => 'Provincial → otra provincia (sale del censo)',
  TrasladoKind.desempleadoAgs => 'Desempleado/a con plaza en AGS Sur (revisar)',
  TrasladoKind.yaEnAgs => 'Ya en AGS Sur (sin cambio)',
};

class TrasladoHit {
  const TrasladoHit({
    required this.row,
    required this.person,
    required this.kind,
    required this.partial,
  });

  final TrasladoRow row;
  final CensusPerson person;
  final TrasladoKind kind;
  final bool partial;
}

class TrasladoReport {
  const TrasladoReport({
    required this.hits,
    required this.notFound,
    required this.ambiguous,
    required this.agsSinDni,
  });

  final List<TrasladoHit> hits;
  final int notFound;
  final int ambiguous;
  final int agsSinDni;
}

String _norm(String s) => s.toUpperCase().replaceAll(RegExp(r'[\s\-.]'), '');

/// 4 digitos centrales (posiciones 4 a 7) de un documento de 9 caracteres.
String? dniMiddle(String dni) {
  final d = _norm(dni);
  if (d.length != 9) return null;
  final m = d.substring(3, 7);
  return RegExp(r'^\d{4}$').hasMatch(m) ? m : null;
}

/// Ventana visible de un documento enmascarado: ***3336** (pos. 3) o
/// ****9533* (pos. 4, pasaportes y similares).
({int off, String d4})? dniWindow(String dni) {
  final d = _norm(dni);
  if (d.length != 9) return null;
  final m = RegExp(r'^\*+(\d{4})\*+$').firstMatch(d);
  if (m != null) {
    return (off: m.group(0)!.indexOf(m.group(1)!), d4: m.group(1)!);
  }
  final c = dniMiddle(d);
  return c == null ? null : (off: 3, d4: c);
}

List<TrasladoRow> readTraslados(Uint8List bytes) {
  final dec = SpreadsheetDecoder.decodeBytes(bytes);
  final out = <TrasladoRow>[];
  final re = RegExp(r'^\s*(\d{4})\s+(.*)$');
  for (final e in dec.tables.entries) {
    final rows = e.value.rows;
    if (rows.isEmpty) continue;
    var hi = 0;
    for (var k = 0; k < rows.length && k < 5; k++) {
      final t = [for (final c in rows[k]) '${c ?? ''}'.toUpperCase()];
      if (t.any((x) => x.contains('DNI')) &&
          t.any((x) => x.contains('APELLIDOS')) &&
          t.any((x) => x.contains('DESTINO'))) {
        hi = k;
        break;
      }
    }
    final head = [for (final c in rows[hi]) '${c ?? ''}'.toUpperCase()];
    final iDni = head.indexWhere((h) => h.contains('DNI'));
    final iName = head.indexWhere((h) => h.contains('APELLIDOS'));
    final iDest = head.indexWhere((h) => h.contains('DESTINO'));
    if (iDni < 0 || iName < 0 || iDest < 0) continue;
    for (final r in rows.skip(hi + 1)) {
      String at(int i) => i < r.length ? '${r[i] ?? ''}'.trim() : '';
      if (at(iDni).isEmpty && at(iName).isEmpty) continue;
      final w = dniWindow(at(iDni));
      final name = at(iName);
      final m = re.firstMatch(at(iDest));
      if (w == null || name.isEmpty || m == null) {
        trasladosSkipped++;
        continue;
      }
      out.add(
        TrasladoRow(
          sheet: e.key,
          dni4: w.d4,
          off: w.off,
          name: name,
          code: m.group(1)!,
          destName: m.group(2)!.trim(),
        ),
      );
    }
  }
  final seen = <String>{};
  return [
    for (final r in out)
      if (seen.add('${r.off}:${r.dni4}:${foldText(r.name)}:${r.code}')) r,
  ];
}

Map<String, List<CensusPerson>> _index(List<CensusPerson> people) {
  final idx = <String, List<CensusPerson>>{};
  for (final p in people) {
    final d = _norm(p.dni);
    if (d.length != 9) continue;
    for (final off in const [3, 4]) {
      final s = d.substring(off, off + 4);
      if (RegExp(r'^\d{4}$').hasMatch(s)) {
        idx.putIfAbsent('$off:$s', () => []).add(p);
      }
    }
  }
  return idx;
}

class _M {
  const _M(this.person, this.score, {this.ambiguous = false});
  final CensusPerson? person;
  final int score;
  final bool ambiguous;
}

_M _find(Map<String, List<CensusPerson>> idx, TrasladoRow r) {
  CensusPerson? best;
  var bestScore = 0;
  var amb = false;
  for (final p in idx['${r.off}:${r.dni4}'] ?? const <CensusPerson>[]) {
    final s = nameMatch(p.name, r.name);
    if (s == 0) continue;
    if (s > bestScore) {
      best = p;
      bestScore = s;
      amb = false;
    } else if (s == bestScore) {
      amb = true;
    }
  }
  return _M(best, bestScore, ambiguous: amb);
}

TrasladoReport analyzeTraslados(
  List<TrasladoRow> rows,
  List<CensusPerson> ags,
  List<CensusPerson> gen,
) {
  final iA = _index(ags);
  final iG = _index(gen);
  final hits = <TrasladoHit>[];
  var notFound = 0;
  var ambiguous = 0;
  for (final r in rows) {
    final a = _find(iA, r);
    final g = _find(iG, r);
    if (a.ambiguous || g.ambiguous) {
      ambiguous++;
      continue;
    }
    final inAgs = a.person != null;
    final person = a.person ?? g.person;
    if (person == null) {
      notFound++;
      continue;
    }
    final score = inAgs ? a.score : g.score;
    final destAgs = trasladosCentrosAgsSur.containsKey(r.code);
    final sevilla = codigoEsSevilla(r.code);
    final center = person.get(CensusKeys.center).trim().toUpperCase();
    final TrasladoKind kind;
    if (inAgs) {
      if (destAgs) {
        kind = center == 'DESEMPLEADOS'
            ? TrasladoKind.desempleadoAgs
            : TrasladoKind.yaEnAgs;
      } else {
        kind = sevilla ? TrasladoKind.agsASevilla : TrasladoKind.agsAProvincia;
      }
    } else if (destAgs) {
      kind = TrasladoKind.provAAgs;
    } else {
      kind = sevilla ? TrasladoKind.provASevilla : TrasladoKind.provAProvincia;
    }
    hits.add(
      TrasladoHit(row: r, person: person, kind: kind, partial: score < 2),
    );
  }
  final sinDni = ags.where((p) => dniMiddle(p.dni) == null).length;
  return TrasladoReport(
    hits: hits,
    notFound: notFound,
    ambiguous: ambiguous,
    agsSinDni: sinDni,
  );
}

/// Diagnostico (solo lectura): cuantos del censo se pueden cruzar y que
/// filas tienen el DNI en el censo pero con otro nombre.
class TrasladoDiag {
  const TrasladoDiag({
    required this.agsTotal,
    required this.agsConDni,
    required this.genTotal,
    required this.genConDni,
    required this.dniSinNombre,
  });

  final int agsTotal;
  final int agsConDni;
  final int genTotal;
  final int genConDni;
  final List<String> dniSinNombre;
}

/// Los dos apellidos iguales y en el mismo orden (APELLIDOS, NOMBRE).
bool _mismosApellidos(String a, String b) {
  const particulas = {
    'de', 'del', 'la', 'las', 'los', 'el', 'y', 'e', 'i', 'da', 'das',
    'do', 'dos', 'van', 'von',
  };
  List<String> ap(String s) {
    final i = s.indexOf(',');
    if (i < 0) return const [];
    return foldText(s.substring(0, i))
        .split(RegExp(r'[\s\-]+'))
        .where((w) => w.isNotEmpty && !particulas.contains(w))
        .toList();
  }

  final x = ap(a), y = ap(b);
  return x.length >= 2 && x.join(' ') == y.join(' ');
}

int _usables(List<CensusPerson> list) {
  final s = <CensusPerson>{};
  for (final v in _index(list).values) {
    s.addAll(v);
  }
  return s.length;
}

TrasladoDiag diagnoseTraslados(
  List<TrasladoRow> rows,
  List<CensusPerson> ags,
  List<CensusPerson> gen,
) {
  final iA = _index(ags);
  final iG = _index(gen);
  final out = <String>[];
  for (final r in rows) {
    final a = _find(iA, r);
    final g = _find(iG, r);
    if (a.person != null || g.person != null || a.ambiguous || g.ambiguous) {
      continue;
    }
    final key = '${r.off}:${r.dni4}';
    final cands = <CensusPerson>[
      ...(iA[key] ?? const <CensusPerson>[]),
      ...(iG[key] ?? const <CensusPerson>[]),
    ];
    for (final c in cands) {
      if (!_mismosApellidos(c.name, r.name)) continue;
      final s = '${r.name} (${r.sheet}) ↔ censo: ${c.name}';
      if (!out.contains(s)) {
        out.add(s);
      }
    }
  }
  return TrasladoDiag(
    agsTotal: ags.length,
    agsConDni: _usables(ags),
    genTotal: gen.length,
    genConDni: _usables(gen),
    dniSinNombre: out,
  );
}

/// Dudosos (mismos apellidos y DNI, otro nombre) con el cambio que tendrian.
List<TrasladoHit> hitsDudosos(
  List<TrasladoRow> rows,
  List<CensusPerson> ags,
  List<CensusPerson> gen,
) {
  final iA = _index(ags);
  final iG = _index(gen);
  final out = <TrasladoHit>[];
  final vistos = <String>{};
  for (final r in rows) {
    final a = _find(iA, r);
    final g = _find(iG, r);
    if (a.person != null || g.person != null || a.ambiguous || g.ambiguous) {
      continue;
    }
    final key = '${r.off}:${r.dni4}';
    for (final c in [...?iA[key], ...?iG[key]]) {
      if (!_mismosApellidos(c.name, r.name)) continue;
      if (!vistos.add('${c.name}|${r.name}|${r.code}')) continue;
      final rep = analyzeTraslados(
        [
          TrasladoRow(
            sheet: r.sheet,
            dni4: r.dni4,
            off: r.off,
            name: c.name,
            code: r.code,
            destName: r.destName,
          ),
        ],
        ags,
        gen,
      );
      for (final h in rep.hits) {
        out.add(
          TrasladoHit(row: r, person: h.person, kind: h.kind, partial: true),
        );
      }
    }
  }
  return out;
}