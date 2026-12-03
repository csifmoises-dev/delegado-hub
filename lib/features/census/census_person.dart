abstract final class CensusKeys {
  static const dni = 'DNI';
  static const name = 'NOMBRE COMPLETO';
  static const category = 'CATEGORIA';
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
}
