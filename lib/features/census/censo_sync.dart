// lib/features/census/censo_sync.dart
import 'dart:typed_data';

import 'package:spreadsheet_decoder/spreadsheet_decoder.dart';

import 'census_person.dart';
import 'traslados_matcher.dart' show nameMatch;

/// Minúsculas, sin tildes ni signos, espacios simples.
String foldCenso(String s) {
  const from = 'áàäâãéèëêíìïîóòöôõúùüûñç';
  const to = 'aaaaaeeeeiiiiooooouuuunc';
  final b = StringBuffer();
  for (final r in s.toLowerCase().runes) {
    final ch = String.fromCharCode(r);
    final i = from.indexOf(ch);
    b.write(i >= 0 ? to[i] : ch);
  }
  return b.toString().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
}

String _cell(dynamic v) {
  if (v == null) return '';
  if (v is double && v == v.truncateToDouble()) return v.toInt().toString();
  return v.toString().trim();
}

String _dni(String s) => s.toUpperCase().replaceAll(RegExp(r'[^0-9A-Z]'), '');

String _tel(String s) {
  final base = RegExp(r'^\d+\.0+$').hasMatch(s.trim()) ? s.split('.').first : s;
  final d = base.replaceAll(RegExp(r'\D'), '');
  return d.length >= 9 ? d.substring(d.length - 9) : '';
}

const _noAgs = {
  'desempleados',
  'fuera del ags',
  'jubilados',
  'externos',
  'desconocido',
  'pte',
};

const _centroAlias = <String, String>{}; // equivalencias de centros del Censo Nuevo (vacía)
String _centroNuevo(String c) => _centroAlias[foldCenso(c)] ?? c.trim();
bool _esDesempleado(CensusPerson p, SyncRow r) =>
    foldCenso(p.get(CensusKeys.link)).contains('desempleado') ||
    p.secondary.any((s) => foldCenso(s).contains('desempleados')) ||
    foldCenso(p.get(CensusKeys.center)) == 'desempleados' ||
    foldCenso(r.company).contains('parad');

final _agsPats = <RegExp>[
  RegExp(r'valme'),
  RegExp(r'tomillar'),
  RegExp(r'\blebrija\b'),
  RegExp(r'\butrera\b'),
  RegExp(r'\barahal\b'),
  RegExp(r'dos hermanas'),
  RegExp(r'los palacios'),
  RegExp(r'\bmoron\b'),
  RegExp(r'coronil'),
  RegExp(r'montellano'),
  RegExp(r'los alcores'),
  RegExp(r'dispositivo de apoyo'),
  RegExp(r'alcala de guadaira'),
  RegExp(r'cabezas de san juan'),
  RegExp(r'\blas cabezas\b'),
  RegExp(r'el rancho'),
  RegExp(r'san francisco'),
  RegExp(r'palmar de troya'),
  RegExp(r'guadalema'),
  RegExp(r'campo de las beatas'),
  RegExp(r'olivar de quinto'),
  RegExp(r'montequinto'),
  RegExp(r'santa ana'),
  RegExp(r'don paulino'),
  RegExp(r'san hilario'),
  RegExp(r'montecillos'),
  RegExp(r'dona mercedes'),
  RegExp(r'las portadas'),
  RegExp(r'(ntra|nuestra) s(ra|enora) de la oliva'),
];

final _notAgs = <RegExp>[
  RegExp(r'domus'),
  RegExp(r'rocio'),
  RegExp(r'alcala del rio'),
  RegExp(r'ayuntamiento'),
  RegExp(r'victoria'),
];

/// El centro (con variantes de escritura) es del AGS Sur.
bool centroEsAgsSur(String center) {
  final f = foldCenso(center);
  if (f.isEmpty || _noAgs.contains(f)) return false;
  if (_notAgs.any((r) => r.hasMatch(f))) return false;
  return _agsPats.any((r) => r.hasMatch(f));
}

bool _dispApoyoSimple(String c) => foldCenso(c) == 'dispositivo de apoyo';

class SyncRow {
  const SyncRow({
    required this.name,
    required this.dni,
    required this.phone,
    required this.center,
    required this.company,
    this.email = '',
    this.category = '',
    this.group = '',
    this.subgroup = '',
  });

  final String name;
  final String dni;
  final String phone;
  final String center;
  final String company;
  final String email;
  final String category;
  final String group;
  final String subgroup;
}

class SyncFill {
  const SyncFill(this.person, this.row, this.value);

  final CensusPerson person;
  final SyncRow row;
  final String value;
}

class SyncReport {
  int fileRows = 0;
  int matchedAgs = 0;
  int matchedGen = 0;
  final List<CensusPerson> agsMissing = [];
  final List<CensusPerson> genMissing = [];
  final List<SyncRow> altasAgs = [];
  final List<SyncRow> altasGen = [];
  final List<SyncRow> altasRevisar = [];
  final List<SyncFill> dniFills = [];
  final List<SyncFill> dniCambios = [];
  final List<SyncFill> bajasEnArchivo = [];
  final List<SyncFill> enNoAfiliados = [];
  final List<SyncFill> phoneFills = [];
  final List<SyncFill> centerFills = [];
  final List<SyncFill> centerReview = [];
  final List<String> dudosos = [];
  final List<String> provinciaEnAgs = [];
  final List<CensusPerson> agsNoEval = [];
  final List<SyncRow> altasJub = [];
  final List<String> mismoNombre = [];

  /// Ausentes del AGS Sur que ya estaban antes del corte y figuran en el Provincial.
  List<CensusPerson> get agsPosibles => [
    for (final p in agsMissing)
      if (!agsNoEval.contains(p)) p,
  ];
}

List<SyncRow> readCensoFile(Uint8List bytes) {
  final dec = SpreadsheetDecoder.decodeBytes(bytes);
  final rows = dec.tables.values.first.rows;
  final h = rows.indexWhere(
    (r) => r.any((c) => c != null && foldCenso('$c') == 'dni'),
  );
  if (h < 0) throw const FormatException('No encuentro la columna DNI');
  final head = [for (final c in rows[h]) foldCenso(_cell(c))];
  final iName = head.indexWhere((x) => x.contains('nombre'));
  final iDni = head.indexWhere((x) => x == 'dni');
  final iCenter = head.indexWhere((x) => x == 'centro trabajo');
  final iCompany = head.indexWhere((x) => x == 'empresa');
  final iPhone = head.indexWhere((x) => x.startsWith('telefono'));
  final iEmail = head.indexWhere((x) => x == 'e mail' || x == 'email');
  final iCat = head.indexWhere((x) => x.startsWith('categoria'));
  final iGroup = head.indexWhere((x) => x == 'grupo sector');
  final iSub = head.indexWhere((x) => x == 'subgrupo sector');
  if (iName < 0 || iDni < 0) {
    throw const FormatException('Faltan las columnas de nombre y DNI');
  }
  final out = <SyncRow>[];
  for (final r in rows.skip(h + 1)) {
    String at(int i) => i >= 0 && i < r.length ? _cell(r[i]) : '';
    final name = at(iName);
    final dni = at(iDni);
    if (name.isEmpty && dni.isEmpty) continue;
    out.add(
      SyncRow(
        name: name,
        dni: dni,
        phone: at(iPhone),
        center: at(iCenter),
        company: at(iCompany),
        email: at(iEmail),
        category: at(iCat),
        group: at(iGroup),
        subgroup: at(iSub),
      ),
    );
  }
  return out;
}

class _Match {
  const _Match(this.idx, this.sure);
  final int idx;
  final bool sure;
}

/// Simulación: compara el archivo con los dos censos. No escribe nada.
SyncReport analyzeCensoSync(
  List<SyncRow> file,
  List<CensusPerson> ags,
  List<CensusPerson> gen, {
  DateTime? corte,
  List<CensusPerson> desaf = const [],
  List<CensusPerson> bajasGen = const [],
}) {
  final rep = SyncReport()..fileRows = file.length;
  final limite = corte ?? DateTime(2026, 12, 9);
  final genDnis = <String>{};
  final genPhones = <String>{};
  for (final p in gen) {
    final d = _dni(p.dni);
    if (d.isNotEmpty) genDnis.add(d);
    final t = _tel(p.phone);
    if (t.isNotEmpty) genPhones.add(t);
  }
  final agsDnis = <String>{};
  final agsPhones = <String>{};
  for (final p in ags) {
    final d = _dni(p.dni);
    if (d.isNotEmpty) agsDnis.add(d);
    final t = _tel(p.phone);
    if (t.isNotEmpty) agsPhones.add(t);
  }
  bool enAgs(CensusPerson p) {
    final d = _dni(p.dni);
    final t = _tel(p.phone);
    return (d.isNotEmpty && agsDnis.contains(d)) ||
        (t.isNotEmpty && agsPhones.contains(t));
  }

  final byDni = <String, int>{};
  final byPhone = <String, List<int>>{};
  for (var i = 0; i < file.length; i++) {
    final d = _dni(file[i].dni);
    if (d.isNotEmpty) byDni.putIfAbsent(d, () => i);
    final t = _tel(file[i].phone);
    if (t.isNotEmpty) byPhone.putIfAbsent(t, () => []).add(i);
  }

  _Match? find(CensusPerson p) {
    final d = _dni(p.dni);
    if (d.isNotEmpty && byDni.containsKey(d)) return _Match(byDni[d]!, true);
    final t = _tel(p.phone);
    if (t.isEmpty) return null;
    _Match? best;
    for (final i in byPhone[t] ?? const <int>[]) {
      var s = nameMatch(p.name, file[i].name);
      if (s < 2) {
        final k = _phoneNameScore(p.name, file[i].name);
        if (k > s) s = k;
      }
      if (s == 0) continue;
      if (best == null || (s == 2 && !best.sure)) best = _Match(i, s == 2);
    }
    return best;
  }

  final agsCenters = <String, String>{};
  for (final p in ags) {
    final c = p.get(CensusKeys.center).trim();
    final f = foldCenso(c);
    if (f.isNotEmpty && !_noAgs.contains(f)) agsCenters.putIfAbsent(f, () => c);
  }

  final used = <int>{};
  final bajaRows = <int>{};
  final inAgs = <int>{};

  void scan(List<CensusPerson> list, bool isAgs) {
    for (final p in list) {
      if (!p.isActive) {
        final mb = find(p);
        if (mb != null && mb.sure) {
          used.add(mb.idx);
          if (!_esJubilado(file[mb.idx].company) && bajaRows.add(mb.idx)) {
            rep.bajasEnArchivo.add(SyncFill(p, file[mb.idx], ''));
          }
        }
        continue;
      }
      final m = find(p);
      if (m == null) {
        if (isAgs) {
          rep.agsMissing.add(p);
        } else if (!enAgs(p) && !_personaJubilada(p)) {
          rep.genMissing.add(p);
        }
        if (isAgs && _noEvaluable(p, limite, genDnis, genPhones)) {
          rep.agsNoEval.add(p);
        }
        continue;
      }
      used.add(m.idx);
      if (isAgs) {
        inAgs.add(m.idx);
        rep.matchedAgs++;
      } else {
        rep.matchedGen++;
      }
      final r = file[m.idx];
      if (!isAgs && inAgs.contains(m.idx)) continue;
      if (!m.sure) {
        rep.dudosos.add('${p.name}  ↔  ${r.name}');
        continue;
      }
      final fd = _dni(r.dni);
      if (fd.isNotEmpty && _dni(p.dni) != fd) {
        if (_dni(p.dni).isEmpty) {
          rep.dniFills.add(SyncFill(p, r, fd));
        } else if (isAgs) {
          rep.dniCambios.add(SyncFill(p, r, fd));
        }
      }
      final ft = _tel(r.phone);
      if (_tel(p.phone).isEmpty && ft.isNotEmpty) {
        rep.phoneFills.add(SyncFill(p, r, ft));
      }
      if (p.get(CensusKeys.center).trim().isEmpty &&
          r.center.trim().isNotEmpty) {
        final cn = _centroNuevo(r.center);
        if (_esDesempleado(p, r) || !isAgs) {
          // desempleados y Provincial: no se informa
        } else {
          final v = agsCenters[foldCenso(cn)];
          if (v != null) {
            rep.centerFills.add(SyncFill(p, r, v));
          } else {
            rep.centerReview.add(SyncFill(p, r, cn));
          }
        }

      }
      if (!isAgs &&
          !inAgs.contains(m.idx) &&
          (centroEsAgsSur(r.center) ||
              foldCenso(r.company).contains('area sur'))) {
        rep.provinciaEnAgs.add(
          '${p.name} · ${r.center.isEmpty ? '(sin centro)' : r.center} · ${r.company}',
        );
      }
    }
  }

  scan(ags, true);
  scan(gen, false);
  for (final p in desaf) {
    final mb = find(p);
    if (mb != null && mb.sure) {
      used.add(mb.idx);
      rep.enNoAfiliados.add(SyncFill(p, file[mb.idx], ''));
    }
  }

  for (var i = 0; i < file.length; i++) {
    if (used.contains(i)) continue;
    final r = file[i];
    if (centroEsAgsSur(r.center) &&
        (!_dispApoyoSimple(r.center) ||
            foldCenso(r.company).contains('area sur'))) {
      if (_esJubilado(r.company)) {
        rep.altasJub.add(r);
      } else {
        rep.altasAgs.add(r);
      }
    } else {
      rep.altasGen.add(r);
    }
  }
  final byName = <String, List<(String, String)>>{};
  for (final p in ags) {
    final k = _nameKey(p.name);
    if (k.isNotEmpty) {
      byName.putIfAbsent(k, () => []).add(('AGS Sur', _dni(p.dni)));
    }
  }
  for (final p in gen) {
    final k = _nameKey(p.name);
    if (k.isNotEmpty) {
      byName.putIfAbsent(k, () => []).add(('Provincial', _dni(p.dni)));
    }
  }
  final dudas = <SyncRow>{};
  for (final r in [...rep.altasAgs, ...rep.altasJub, ...rep.altasGen]) {
    final hits = byName[_nameKey(r.name)];
    if (hits == null) continue;
    final d = _dni(r.dni);
    for (final h in hits) {
      if (h.$2 != d) {
        rep.mismoNombre.add(
          '${r.name}: archivo ${r.dni} · ya en ${h.$1} con '
          '${h.$2.isEmpty ? '(sin DNI)' : h.$2}',
        );
        break;
      }
    }
  }
  rep.altasAgs.removeWhere(dudas.contains);
  rep.altasJub.removeWhere(dudas.contains);
  rep.altasGen.removeWhere(dudas.contains);
    if (bajasGen.isNotEmpty) {
      final bDnis = <String>{};
      final bPhones = <String, List<String>>{};
      for (final x in bajasGen) {
        final d = _dni(x.dni);
        if (d.isNotEmpty) bDnis.add(d);
        final t = _tel(x.phone);
        if (t.isNotEmpty) bPhones.putIfAbsent(t, () => []).add(x.name);
      }
      rep.altasGen.removeWhere((r) {
        final d = _dni(r.dni);
        if (d.isNotEmpty && bDnis.contains(d)) return true;
        for (final n in bPhones[_tel(r.phone)] ?? const <String>[]) {
          if (nameMatch(n, r.name) > 0 || _phoneNameScore(n, r.name) > 0) {
            return true;
          }
        }
        return false;
      });
    }
  return rep;
}

// --- Teléfono igual: nombres parecidos aunque cambie el orden o una letra ---
List<String> _toks(String s) =>
    foldCenso(s).split(' ').where((t) => t.length >= 3).toList();

bool _lev1(String a, String b) {
  if ((a.length - b.length).abs() > 1) return false;
  var i = 0;
  while (i < a.length && i < b.length && a[i] == b[i]) {
    i++;
  }
  if (a.length == b.length) return a.substring(i + 1) == b.substring(i + 1);
  return a.length > b.length
      ? a.substring(i + 1) == b.substring(i)
      : b.substring(i + 1) == a.substring(i);
}

bool _tokSim(String a, String b) {
  if (a == b) return true;
  if (a.length >= 4 &&
      b.length >= 4 &&
      (a.startsWith(b) || b.startsWith(a))) {
    return true;
  }
  return a.length >= 5 && b.length >= 5 && _lev1(a, b);
}

/// 2 = segura, 1 = dudosa, 0 = nada en común. Solo se usa con teléfono igual.
int _phoneNameScore(String a, String b) {
  final ta = _toks(a);
  final tb = _toks(b).toList();
  var shared = 0;
  for (final x in ta) {
    final j = tb.indexWhere((y) => _tokSim(x, y));
    if (j >= 0) {
      shared++;
      tb.removeAt(j);
    }
  }
  final longest = ta.length > _toks(b).length ? ta.length : _toks(b).length;
  if (shared >= 2 && shared * 2 > longest) return 2;
  return shared >= 1 ? 1 : 0;
}


// --- Bloque 1: ausentes evaluables, jubilados y nombres repetidos ---
String _nameKey(String s) {
  const skip = {'de', 'del', 'la', 'los', 'las', 'y'};
  final t = foldCenso(s)
      .split(' ')
      .where((x) => x.isNotEmpty && !skip.contains(x))
      .toList()
    ..sort();
  return t.join(' ');
}

/// Empresa SANIDAD JUBILADOS (el valor mezclado PARADOS/JUBILADOS no cuenta).
bool _esJubilado(String company) {
  final f = foldCenso(company);
  return f.contains('jubilad');
}

bool _personaJubilada(CensusPerson p) =>
    foldCenso(p.get(CensusKeys.center)).contains('jubilad') ||
    foldCenso(p.values['EMPRESA'] ?? '').contains('jubilad');

DateTime? _parseFecha(String s) {
  final m = RegExp(r'(\d{1,2})/(\d{1,2})/(\d{4})').firstMatch(s);
  if (m == null) return null;
  return DateTime(
    int.parse(m.group(3)!),
    int.parse(m.group(2)!),
    int.parse(m.group(1)!),
  );
}

/// No se puede saber si se dio de baja: alta posterior al corte del archivo,
/// o nunca estuvo en el Provincial.
bool _noEvaluable(
  CensusPerson p,
  DateTime limite,
  Set<String> genDnis,
  Set<String> genPhones,
) {
  final f = _parseFecha(p.values['FECHA ALTA'] ?? '');
  if (f != null && f.isAfter(limite)) return true;
  final d = _dni(p.dni);
  final t = _tel(p.phone);
  final enGen =
      (d.isNotEmpty && genDnis.contains(d)) ||
      (t.isNotEmpty && genPhones.contains(t));
  return !enGen;
}