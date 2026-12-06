import 'package:material_ui/material_ui.dart';

import '../../core/security/google_config.dart';

class CensusSource {
  const CensusSource({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.sheetId,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String sheetId;
}

// Para añadir un censo: copia un bloque, cambia título, icono e ID de la hoja.
// El ID es el texto entre /d/ y /edit del enlace de Drive.
const censusSources = <CensusSource>[
  CensusSource(
    title: 'CENSO AGS SUR DE SEVILLA',
    subtitle: 'Afiliados del Área de Gestión Sanitaria Sur',
    icon: Icons.local_hospital,
    sheetId: censusSheetId,
  ),
  CensusSource(
    title: 'CENSO GENERAL CSIF SEVILLA',
    subtitle: 'Afiliados de CSIF en toda la provincia',
    icon: Icons.public,
    sheetId: censusGeneralSheetId,
  ),
];
