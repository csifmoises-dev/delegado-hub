// lib/features/census/census_person.dart
abstract final class CensusKeys {
  static const dni = 'DNI';
  static const dniValid = 'VALIDEZ DNI';
  static const name = 'NOMBRE COMPLETO';
  static const category = 'CATEGORIA';
  static const categoryExtra = 'CATEGORIAS SECUNDARIAS';
  static const link = 'VINCULACION';
  static const center = 'CENTRO TRABAJO';
  static const service = 'SERVICIO';
  static const phone = 'TELEFONO';
  static const email = 'EMAIL';
  static const status = 'ESTADO';
  static const bajaDate = 'FECHA BAJA';
  static const bajaReason = 'MOTIVO BAJA';
  static const altaDate = 'FECHA ALTA';
  static const modified = 'ULTIMA MODIFICACION';
}

/// "A; B; C" -> [A, B, C] (sin vacíos ni repetidos, ignora mayúsculas).
List<String> splitCategories(String raw) {
  final seen = <String>{};
  final out = <String>[];
  for (final p in raw.split(';')) {
    final t = p.trim();
    if (t.isNotEmpty && seen.add(t.toLowerCase())) out.add(t);
  }
  return out;
}

/// Une categorías en el formato de la hoja: ordenadas y separadas por "; ".
String joinCategories(Iterable<String> values) {
  final list = splitCategories(values.join(';'));
  list.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  return list.join('; ');
}

class CensusPerson {
  CensusPerson({required this.row, required this.values});

  final int row;
  final Map<String, String> values;

  String get(String key) => values[key] ?? '';
  String get dni => get(CensusKeys.dni);
  String get name => get(CensusKeys.name);
  String get phone => get(CensusKeys.phone);
  String get email => get(CensusKeys.email);
  String get status => get(CensusKeys.status);
  bool get isActive => status.toUpperCase() != 'BAJA';

  /// Categorías secundarias de la ficha.
  List<String> get secondary => splitCategories(get(CensusKeys.categoryExtra));

  /// Principal + secundarias, sin repetir.
  List<String> get allCategories =>
      splitCategories([get(CensusKeys.category), ...secondary].join(';'));

  /// La hoja tiene la columna de categorías secundarias.
  bool get hasExtraColumn => values.containsKey(CensusKeys.categoryExtra);
}
