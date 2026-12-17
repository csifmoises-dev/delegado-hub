// lib/features/census/traslados_destinos.dart
/// Destinos del listado de traslados que pertenecen al AGS Sur
/// (codigo de 4 cifras -> centro). Anade aqui los que falten.
/// OJO: el nombre debe coincidir con la lista de centros del censo.
const trasladosCentrosAgsSur = <String, String>{
  '8925': 'H. VALME',
  '8218': 'DISPOSITIVO DE APOYO SEVILLA SUR',
};

/// Nombre con el que se escribe en el censo cada centro del listado
/// (codigo -> nombre del censo). Un codigo que no este aqui debe salir en el
/// resumen como "centro sin tabla". Todos los nombres confirmados por el usuario.
const trasladosCentroCenso = <String, String>{
  // Almeria
  '1002': 'H. DE PONIENTE',
  '1920': 'H. TORRECARDENAS',
  '1921': 'H. LA INMACULADA',
  // Cadiz
  '2920': 'H. PUERTA DEL MAR',
  '2921': 'H. DE PUERTO REAL',
  '2922': 'H. DE LA LINEA DE LA CONCEPCION',
  '2923': 'H. PUNTA DE EUROPA',
  '2924': 'H. DE JEREZ DE LA FRONTERA',
  // Cordoba
  '3920': 'H. REINA SOFIA',
  '3921': 'H. INFANTA MARGARITA',
  '3990': 'H. VALLE DE LOS PEDROCHES',
  // Granada
  '4920': 'H. VIRGEN DE LAS NIEVES',
  '4922': 'H. SANTA ANA',
  '4923': 'H. DE BAZA',
  '4926': 'H. SAN CECILIO',
  // Huelva
  '5920': 'H. JUAN RAMON JIMENEZ',
  '5921': 'H. INFANTA ELENA',
  '5922': 'H. DE RIOTINTO',
  // Jaen
  '6002': 'H. ALTO GUADALQUIVIR',
  '6920': 'H. DE JAEN',
  '6921': 'H. SAN JUAN DE LA CRUZ',
  '6922': 'H. SAN AGUSTIN',
  // Malaga
  '7002': 'H. COSTA DEL SOL',
  '7920': 'H. REGIONAL DE MALAGA',
  '7921': 'H. VIRGEN DE LA VICTORIA',
  '7922': 'H. DE LA SERRANIA',
  '7923': 'H. DE LA AXARQUIA',
  '7924': 'H. DE ANTEQUERA',
  // Sevilla
  '8217': 'DISPOSITIVO DE APOYO SEVILLA',
  '8218': 'DISPOSITIVO DE APOYO SEVILLA SUR',
  '8219': 'DISPOSITIVO DE APOYO ALJARAFE',
  '8220': 'DISPOSITIVO DE APOYO SEVILLA NORTE',
  '8221': 'DISPOSITIVO DE APOYO SEVILLA ESTE',
  '8920': 'H. VIRGEN DEL ROCIO',
  '8921': 'H. MACARENA',
  '8925': 'H. VALME',
  '8960': 'C.T.T.C. SEVILLA',
  '8990': 'HOSPITAL MERCED DE OSUNA',
};

/// Todos los centros del listado, ordenados, para los desplegables.
final List<String> trasladosHospitales =
    (trasladosCentroCenso.values.toSet().toList()..sort());

/// Sevilla = codigos que empiezan por 8.
bool codigoEsSevilla(String c) => c.startsWith('8');
