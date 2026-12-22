// lib/features/census/name_match.dart
//
// Comparacion de nombres de personas. Solo se usa junto a una coincidencia
// de DNI (4 digitos en la misma posicion): el nombre decide entre los
// candidatos, nunca empareja solo. Todo se calcula en local, sin guardar ni
// registrar nombres.
//
// Formato esperado: "APELLIDOS, NOMBRE" (siempre con coma). Se comparan por
// separado los apellidos (en orden: primero con primero, segundo con segundo)
// y los nombres de pila. Las particulas (DE, DEL, LA...) se ignoran donde
// esten. Un nombre sin coma usa el metodo antiguo de bolsa de palabras y se
// cuenta en [nameMatchSinComa] para avisar.
import 'dart:math';

enum NameLevel { no, dudoso, probable, igual }

/// Veces que se ha comparado un nombre sin coma (aviso de datos).
int nameMatchSinComa = 0;

/// Particulas que se ignoran (palabra entera). SAN, SANTA y SANTOS no.
const _stop = {
  'DE', 'DEL', 'LA', 'LAS', 'LOS', 'EL', 'Y', 'E', 'I',
  'DA', 'DAS', 'DO', 'DOS', 'VAN', 'VON',
};

/// Abreviaturas, diminutivos y transliteraciones (tabla cerrada).
const _canon = {
  'FCO': 'FRANCISCO',
  'FRAN': 'FRANCISCO',
  'PACO': 'FRANCISCO',
  'CURRO': 'FRANCISCO',
  'PEPE': 'JOSE',
  'LOLA': 'DOLORES',
  'NACHO': 'IGNACIO',
  'CHARO': 'ROSARIO',
  'CONCHI': 'CONCEPCION',
  'MANOLO': 'MANUEL',
  'MOHAMMED': 'MOHAMED',
  'MOHAMAD': 'MOHAMED',
  'MOHAMMAD': 'MOHAMED',
  'MUHAMMAD': 'MOHAMED',
  'MUHAMED': 'MOHAMED',
};

/// Nombres parecidos que NO son erratas el uno del otro.
const _noConfundir = {
  'MARIA|MARTA',
  'MARIA|MARINA',
  'MARIA|MARISA',
};

/// Nombres completos muy corrientes que ademas pueden ser el comienzo de
/// otro (JOSE/JOSEFA, MAR/MARIA). Si la plantilla trae uno de ellos cortado,
/// no se da por recorte seguro: queda como dudoso.
const _completos = {
  'ANA', 'ANGEL', 'DANIEL', 'ELISA', 'ELISABET', 'ENRIQUE', 'EVA', 'IVAN',
  'JOSE', 'JUAN', 'JULIA', 'LUCIA', 'LUIS', 'MANUEL', 'MAR', 'MARIA',
  'MILAGROS', 'RAFAEL', 'ROSA', 'SARA', 'VICTOR', 'VICTORIA',
};

String _fold(String s) {
  const from =
      '\u00C1\u00C0\u00C4\u00C2\u00C3\u00C9\u00C8\u00CB\u00CA\u00CD\u00CC\u00CF\u00CE'
      '\u00D3\u00D2\u00D6\u00D4\u00D5\u00DA\u00D9\u00DC\u00DB\u00D1\u00C7';
  const to = 'AAAAAEEEEIIIIOOOOOUUUUNC';
  final u = s.replaceAll(RegExp('[\u0300-\u036f]'), '').toUpperCase();
  final b = StringBuffer();
  for (final r in u.runes) {
    final c = String.fromCharCode(r);
    final i = from.indexOf(c);
    b.write(i >= 0 ? to[i] : c);
  }
  return b.toString();
}

/// Palabras normalizadas (sin tildes, mayusculas, sin particulas, con
/// equivalencias aplicadas y sin repetir). Se usa para nombres sin coma.
List<String> nameWords(String s) {
  final raw = _fold(s)
      .split(RegExp(r'[^A-Z]+'))
      .where((t) => t.isNotEmpty && !_stop.contains(t))
      .toList();
  final out = <String>[];
  for (final t in raw) {
    var w = t;
    if ((t == 'M' || t == 'MA') && raw.length >= 2) w = 'MARIA';
    w = _canon[w] ?? w;
    if (!out.contains(w)) out.add(w);
  }
  return out;
}

Set<String> nameTokens(String s) => nameWords(s).toSet();

int _lev(String a, String b) {
  var prev = List<int>.generate(b.length + 1, (j) => j);
  for (var i = 1; i <= a.length; i++) {
    final cur = List<int>.filled(b.length + 1, 0);
    cur[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final c = a[i - 1] == b[j - 1] ? 0 : 1;
      cur[j] = min(min(cur[j - 1] + 1, prev[j] + 1), prev[j - 1] + c);
    }
    prev = cur;
  }
  return prev[b.length];
}

double _jaro(String s, String t) {
  if (s == t) return 1;
  final sl = s.length, tl = t.length;
  if (sl == 0 || tl == 0) return 0;
  final range = max(0, max(sl, tl) ~/ 2 - 1);
  final sm = List<bool>.filled(sl, false);
  final tm = List<bool>.filled(tl, false);
  var m = 0;
  for (var i = 0; i < sl; i++) {
    final lo = max(0, i - range);
    final hi = min(tl - 1, i + range);
    for (var j = lo; j <= hi; j++) {
      if (!tm[j] && s[i] == t[j]) {
        sm[i] = true;
        tm[j] = true;
        m++;
        break;
      }
    }
  }
  if (m == 0) return 0;
  var k = 0, trans = 0;
  for (var i = 0; i < sl; i++) {
    if (sm[i]) {
      while (!tm[k]) {
        k++;
      }
      if (s[i] != t[k]) trans++;
      k++;
    }
  }
  final mm = m.toDouble();
  return (mm / sl + mm / tl + (mm - trans / 2) / mm) / 3;
}

double _jw(String a, String b) {
  final j = _jaro(a, b);
  var p = 0;
  while (p < 4 && p < a.length && p < b.length && a[p] == b[p]) {
    p++;
  }
  return j + p * 0.1 * (1 - j);
}

/// Solo cambia la A/O final (MANUEL/MANUELA, ANGELO/ANGELA): otra persona.
bool _soloVocalFinal(String a, String b) {
  final s = a.length <= b.length ? a : b;
  final l = a.length <= b.length ? b : a;
  bool ao(String c) => c == 'A' || c == 'O';
  if (l.length == s.length + 1) {
    return l.startsWith(s) && ao(l[l.length - 1]);
  }
  if (l.length == s.length) {
    return l.substring(0, l.length - 1) == s.substring(0, s.length - 1) &&
        ao(l[l.length - 1]) &&
        ao(s[s.length - 1]);
  }
  return false;
}

/// 1,0 exacta; 0,85 errata (solo palabras de 5 letras o mas); 0,5 inicial.
double _sim(String a, String b) {
  if (a == b) return 1.0;
  if (a.length == 1 && b.length > 1) return b.startsWith(a) ? 0.5 : 0.0;
  if (b.length == 1 && a.length > 1) return a.startsWith(b) ? 0.5 : 0.0;
  final m = min(a.length, b.length);
  if (m < 5) return 0.0;
  final key = a.compareTo(b) < 0 ? '$a|$b' : '$b|$a';
  if (_noConfundir.contains(key)) return 0.0;
  if (_soloVocalFinal(a, b)) return 0.0;
  final lim = m <= 8 ? 1 : 2;
  if ((a.length - b.length).abs() > lim) return 0.0;
  if (_lev(a, b) > lim) return 0.0;
  return _jw(a, b) >= 0.92 ? 0.85 : 0.0;
}

/// Errata dudosa: palabras largas con hasta 2 letras de diferencia (0,7).
double _simD(String a, String b) {
  if (min(a.length, b.length) >= 7 &&
      (a.length - b.length).abs() <= 2 &&
      _lev(a, b) <= 2 &&
      _jw(a, b) >= 0.92) {
    return 0.7;
  }
  return 0.0;
}

/// Apellidos: sin iniciales ni recortes. Una palabra suelta solo si exacta.
double _sAp(String a, String b) {
  if (a.length == 1 || b.length == 1) return a == b ? 1.0 : 0.0;
  final v = _sim(a, b);
  return v >= 0.85 ? v : _simD(a, b);
}

/// Nombres de pila. Si el lado esta recortado (campo cortado a 10
/// caracteres), su ultima palabra puede ser el comienzo de la otra (0,9);
/// si ya es un nombre completo corriente (JOSE, MAR), solo dudoso (0,7).
double _sNom(String x, String y, bool xCut, bool yCut) {
  final v = _sim(x, y);
  if (v > 0) return v;
  if (xCut && x.length >= 3 && x.length < y.length && y.startsWith(x)) {
    return _completos.contains(x) ? 0.7 : 0.9;
  }
  if (yCut && y.length >= 3 && y.length < x.length && x.startsWith(y)) {
    return _completos.contains(y) ? 0.7 : 0.9;
  }
  return _simD(x, y);
}

typedef _Parsed = ({List<String> ap, List<String> nom, int nomLen});

/// "APELLIDOS, NOMBRE" -> palabras de cada parte. Null si no hay coma.
_Parsed? _parse(String n) {
  final f = _fold(n);
  final i = f.indexOf(',');
  if (i < 0) return null;
  List<String> tk(String x) => x
      .split(RegExp(r'[^A-Z]+'))
      .where((t) => t.isNotEmpty && !_stop.contains(t))
      .toList();
  final ap = tk(f.substring(0, i));
  final resto = f.substring(i + 1);
  var nom = tk(resto);
  if (ap.isEmpty || nom.isEmpty) return null;
  final cuantos = nom.length;
  nom = [
    for (final t in nom)
      _canon[(t == 'M' || t == 'MA') && cuantos >= 2 ? 'MARIA' : t] ??
          ((t == 'M' || t == 'MA') && cuantos >= 2 ? 'MARIA' : t),
  ];
  return (ap: ap, nom: nom, nomLen: resto.trim().length);
}

/// Apellidos, en orden. exacto / errata / dudosa / no.
String _cmpAp(List<String> a, List<String> b) {
  final s = a.length <= b.length ? a : b;
  final l = a.length <= b.length ? b : a;
  final sims = [for (var i = 0; i < s.length; i++) _sAp(s[i], l[i])];
  if (sims.any((x) => x == 0.0)) return 'no';
  if (s.length < l.length) return 'dudosa'; // un solo apellido
  if (sims.every((x) => x == 1.0)) return 'exacto';
  if (sims.every((x) => x >= 0.85)) return 'errata';
  return 'dudosa';
}

/// Nombres de pila. igual / prob / dudoso / no.
String _cmpNom(List<String> a, List<String> b, bool cutA, bool cutB) {
  final sIsA = a.length <= b.length;
  final s = sIsA ? a : b;
  final l = sIsA ? b : a;
  double sc(int i, int j) {
    if (sIsA) {
      return _sNom(s[i], l[j], cutA && i == s.length - 1, cutB && j == l.length - 1);
    }
    return _sNom(l[j], s[i], cutA && j == l.length - 1, cutB && i == s.length - 1);
  }

  final pos = <int>[];
  var j0 = 0;
  var ok = true;
  for (var i = 0; i < s.length; i++) {
    int? f;
    for (var j = j0; j < l.length; j++) {
      if (sc(i, j) > 0) {
        f = j;
        break;
      }
    }
    if (f == null) {
      ok = false;
      break;
    }
    pos.add(f);
    j0 = f + 1;
  }
  if (ok) {
    final sims = [for (var i = 0; i < s.length; i++) sc(i, pos[i])];
    var prefijo = true;
    for (var i = 0; i < pos.length; i++) {
      if (pos[i] != i) prefijo = false;
    }
    // MARIA inicial que falta en el otro nombre: compatible.
    var sinMaria = l.length == s.length + 1 && l[0] == 'MARIA';
    if (sinMaria) {
      for (var i = 0; i < pos.length; i++) {
        if (pos[i] != i + 1) sinMaria = false;
      }
    }
    if (s.length == l.length && sims.every((x) => x == 1.0)) return 'igual';
    if (sims.any((x) => x == 0.7)) return 'dudoso';
    if (sims.every((x) => x == 0.5)) return 'dudoso'; // solo iniciales
    if (prefijo || sinMaria) return 'prob';
    return 'dudoso'; // encaja, pero con huecos
  }
  // Mismos nombres en otro orden: encaja pero no es lo mismo.
  if (s.length == l.length && s.length >= 2) {
    final rest = List<int>.generate(l.length, (j) => j);
    for (var i = 0; i < s.length; i++) {
      final c = rest.where((j) => sc(i, j) > 0).toList();
      if (c.isEmpty) return 'no';
      rest.remove(c.first);
    }
    return 'dudoso';
  }
  return 'no';
}

/// Metodo antiguo (bolsa de palabras) para nombres sin coma.
NameLevel _nivelBolsa(String a, String b) {
  final x = nameWords(a);
  final y = nameWords(b);
  if (x.isEmpty || y.isEmpty) return NameLevel.no;
  if (x.length == y.length && x.toSet().containsAll(y)) return NameLevel.igual;
  final short = x.length <= y.length ? x : y;
  final long = x.length <= y.length ? y : x;
  final pairs = <({int i, int j, double s})>[];
  for (var i = 0; i < short.length; i++) {
    for (var j = 0; j < long.length; j++) {
      final s = _sim(short[i], long[j]);
      if (s > 0) pairs.add((i: i, j: j, s: s));
    }
  }
  pairs.sort((p, q) => q.s.compareTo(p.s));
  final usedI = <int>{};
  final usedJ = <int>{};
  var sum = 0.0;
  var strong = 0, exact = 0, init = 0;
  for (final p in pairs) {
    if (usedI.contains(p.i) || usedJ.contains(p.j)) continue;
    usedI.add(p.i);
    usedJ.add(p.j);
    sum += p.s;
    if (p.s >= 0.85) strong++;
    if (p.s == 1.0) exact++;
    if (p.s == 0.5) init++;
  }
  final n = short.length;
  if (exact == n && n >= 2) return NameLevel.probable;
  if (strong >= 2 && sum / n >= 0.8) return NameLevel.probable;
  if (strong >= 1 || init >= 2) return NameLevel.dudoso;
  return NameLevel.no;
}

/// Nivel de parecido entre dos nombres "APELLIDOS, NOMBRE".
/// igual: apellidos y nombres identicos, en orden.
/// probable: apellidos iguales (o con errata clara) y nombres compatibles
///   (un nombre de menos, inicial, recorte, errata clara o MARIA inicial
///   ausente).
/// dudoso: encaja pero no es lo mismo (mismos nombres en otro orden, un solo
///   apellido, errata dudosa, solo iniciales).
/// no: el resto. Apellidos distintos o en otro orden son siempre no.
/// [aRecortado] / [bRecortado]: ese nombre viene de un listado que corta el
/// campo del nombre de pila a 10 caracteres (la plantilla).
NameLevel nameLevel(
  String a,
  String b, {
  bool aRecortado = false,
  bool bRecortado = false,
}) {
  final pa = _parse(a);
  final pb = _parse(b);
  if (pa == null || pb == null) {
    nameMatchSinComa++;
    return _nivelBolsa(a, b);
  }
  final ap = _cmpAp(pa.ap, pb.ap);
  if (ap == 'no') return NameLevel.no;
  final nm = _cmpNom(
    pa.nom,
    pb.nom,
    aRecortado && pa.nomLen == 10,
    bRecortado && pb.nomLen == 10,
  );
  if (nm == 'no') return NameLevel.no;
  if (ap == 'exacto' && nm == 'igual') return NameLevel.igual;
  if ((ap == 'exacto' || ap == 'errata') && (nm == 'igual' || nm == 'prob')) {
    return NameLevel.probable;
  }
  return NameLevel.dudoso;
}

/// Contrato historico: 0 = no coincide (o dudoso), 1 = probable, 2 = igual.
int nameMatch(
  String a,
  String b, {
  bool aRecortado = false,
  bool bRecortado = false,
}) => switch (nameLevel(
  a,
  b,
  aRecortado: aRecortado,
  bRecortado: bRecortado,
)) {
  NameLevel.igual => 2,
  NameLevel.probable => 1,
  _ => 0,
};