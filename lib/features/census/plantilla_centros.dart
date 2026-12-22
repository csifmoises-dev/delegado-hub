// lib/features/census/plantilla_centros.dart
import 'census_search.dart';

const _equivalencias = {
  'HOSP.UNIVER.NTRA.SRA.VALME': 'H. VALME',
  'HOSPITAL EL TOMILLAR': 'H. TOMILLAR',
  'HOSP. A.R. UTRERA': 'HARE UTRERA',
  'HOSP. A.R. MORÓN DE LA FRA.': 'HARE MORON',
  'HOSP. A.R. LEBRIJA': 'HARE LEBRIJA',
  'Hospital de Alta Resolución de Lebrija.': 'HARE LEBRIJA',
  'DISPOS. APOYO SEVILLA SUR': 'DISPOSITIVO DE APOYO SUR DE SEVILLA',
  'C.P.E. ALCALA GUADAIRA': 'C.P.E. ALCALA DE GUADAIRA',
  'C.P.E. MORON FRONTERA': 'C.P.E. MORON',
  'C.S. DON PAULINO GARCIA DONAS': 'C.S. DON PAULINO (DOS HERMANAS)',
  'C.S. DOÑA MERCEDES (DOS HERMANAS A)': 'C.S. DOÑA MERCEDES (DOS HERMANAS)',
  'C.S. SAN HILARIO (DOS HERMANAS B)': 'C.S. SAN HILARIO (DOS HERMANAS)',
  'C.S. SANTA ANA (DOS HERMANAS C)': 'C.S. SANTA ANA',
  'C.S. EL CORONIL DON JULIO BORREGUERO': 'C.S. EL CORONIL',
  'C.S. LAS CABEZAS DE SAN JUAN': 'C.S. LAS CABEZAS',
  'C.S. LEBRIJA NTRA. SRA. DEL CASTILLO': 'C.S. LEBRIJA',
  'C.S. LOS MONTECILLOS': 'C.S. LOS MONTECILLOS (DOS HERMANAS)',
  'C.S. LOS PALACIOS NTRA. SRA. DE LAS NIEVES': 'C.S. LAS NIEVES (LOS PALACIOS)',
  'C.S. LOS PALACIOS SAN ISIDRO': 'C.S. SAN ISIDRO (LOS PALACIOS)',
  'C.S. MONTEQUINTO': 'C.S. MONTEQUINTO (DOS HERMANAS)',
  'C.S. MONTEQUINTO OLIVAR DE QUINTO': 'C.S. OLIVAR DE QUINTO (DOS HERMANAS)',
  'C.S. MORÓN SAN FRANCISCO': 'C.S. SAN FRANCISCO',
  'C.S. NTA. SRA. DE LA OLIVA': 'C.S. NTRA SRA DE LA OLIVA',
  'C.S. PRINCIPE DE ASTURIAS (UTRERA NORTE)': 'C.S. UTRERA NORTE',
  'C.L. EL PALMAR DE TROYA': 'CONS PALMAR DE TROYA',
  'C.L. TRAJANO': 'C.S. GUADALEMA Y TRAJANO',
};

String _clave(String s) => foldText(s).replaceAll(RegExp(r'\s+'), ' ').trim();

final _porClave = {
  for (final e in _equivalencias.entries) _clave(e.key): e.value,
};

/// Nombre de nuestro censo para un centro de la plantilla (o el mismo).
String centroNuestro(String centro) => _porClave[_clave(centro)] ?? centro;