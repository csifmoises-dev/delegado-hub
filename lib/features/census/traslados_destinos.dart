// lib/features/census/traslados_destinos.dart
/// Destinos del listado de traslados que pertenecen al AGS Sur
/// (codigo de 4 cifras -> centro). Anade aqui los que falten.
/// OJO: el nombre debe coincidir con la lista de centros del censo.
const trasladosCentrosAgsSur = <String, String>{
  '8925': 'H. VALME',
  '8218': 'DISPOSITIVO DE APOYO',
};

/// Sevilla = codigos que empiezan por 8.
bool codigoEsSevilla(String c) => c.startsWith('8');
