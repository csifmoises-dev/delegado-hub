// lib/features/groups/group_sections.dart
//
// Reparto oficial de los grupos en secciones (A1/A2/C1/C2 Sanitario, A1/A2/C1/C2
// GyS y Grupo E), con una entrada especial "Todas las categorías".
//
// La comparación de nombres se hace con normalizeTerm, así que tildes,
// mayúsculas y espacios no afectan. Los nombres antiguos de desiredGroups se
// traducen con el mapa de alias antes de clasificar. Si un grupo no encaja en
// ninguna sección, cae en "Otros" en vez de desaparecer.

import 'group_model.dart';
import 'group_terms.dart';

/// Título de la entrada especial que agrupa a todos los grupos.
const String todasLasCategorias = 'Todas las categorías';

/// Una sección de la pantalla de grupos y del selector de destinatarios.
class GroupSection {
  const GroupSection({required this.title, required this.groupNames});

  final String title;
  final List<String> groupNames;
}

/// Alias: nombre antiguo de desiredGroups -> nombre actual del mapa.
/// (Misma idea que group_renames.dart, pero aplicada al nombre del grupo.)
const Map<String, String> _aliases = {
  'Médico/a de Familia': 'Médico/a Familia',
  'Epidemiólogo/a de Atención Primaria': 'Epidemiólogo/a Atención Primaria',
  'Farmacéutico/a de Atención Primaria': 'Farmacéutico Atención Primaria',
  'Enfermero/a Especialista en Salud Mental':
      'Enfermero/a Especialista en Enfermería de Salud Mental',
  'Enfermero/a Especialista Obstétrico-Ginecológica (Matrón/a)': 'Enfermero/a Especialista en Enfermería Obstétrico-Ginecológica (Matrón/a)',
  'Enfermero/a Especialista Familiar y Comunitaria':
      'Enfermero/a Especialista en Enfermería familiar y comunitaria',
  'Enfermero/a Especialista Pediátrica':
      'Enfermero/a Especialista en Enfermería Pediátrica',
  'TCAE': 'Técnico/a en Cuidados Auxiliares de Enfermería',
  'Técnico/a Superior PRL - Ergonomía y Psicosociología Aplicada': 'Técnico/a Superior en Prevención de Riesgos Laborales-Ergonomía y Psicosociología Aplicada',
  'Técnico/a Superior PRL - Higiene Industrial': 'Técnico/a Superior en Prevención de Riesgos Laborales-Higiene Industrial',
  'Técnico/a Superior PRL - Seguridad en el Trabajo': 'Técnico/a Superior en Prevención de Riesgos Laborales-Seguridad en el Trabajo',
  'TMEI': 'Técnico/a Especialista en Mantenimiento de Edificios e Instalaciones Industriales',
  'Técnico/a Intermedio/a en PRL':
      'Técnico/a Intermedio/a en Prevención de Riesgos Laborales',
};

final Map<String, String> _aliasByKey = {
  for (final e in _aliases.entries) normalizeTerm(e.key): e.value,
};

/// Las nueve secciones, en el orden en que se muestran.
const List<GroupSection> groupSections = [
  GroupSection(
    title: 'A1 Sanitario',
    groupNames: [
      'FEA Alergología',
      'FEA Anatomía Patológica',
      'FEA Anestesiología y Reanimación',
      'FEA Angiología y Cirugía Vascular',
      'FEA Aparato Digestivo',
      'FEA Cardiología',
      'FEA Cirugía Cardiovascular',
      'FEA Cirugía General y Aparato Digestivo',
      'FEA Cirugía Oral y Maxilofacial',
      'FEA Cirugía Ortopédica y Traumatología',
      'FEA Cirugía Pediátrica',
      'FEA Cirugía Plástica, Estética y Reparadora',
      'FEA Cirugía Torácica',
      'FEA Dermatología Médico Quirúrgica y Venerología',
      'FEA Endocrinología y Nutrición',
      'FEA Farmacia Hospitalaria',
      'FEA Farmacología Clínica',
      'FEA Hematología y Hemoterapia',
      'FEA Inmunología',
      'FEA Laboratorio Clínico',
      'FEA Medicina Física y Rehabilitación',
      'FEA Medicina Intensiva',
      'FEA Medicina Interna',
      'FEA Medicina Nuclear',
      'FEA Medicina Preventiva',
      'FEA Microbiología y Parasitología',
      'FEA Nefrología',
      'FEA Neumología',
      'FEA Neurocirugía',
      'FEA Neurofisiología Clínica',
      'FEA Neurología',
      'FEA Obstetricia y Ginecología',
      'FEA Oftalmología',
      'FEA Oncología Médica',
      'FEA Oncología Radioterápica',
      'FEA Otorrinolaringología',
      'FEA Pediatría',
      'FEA Psicología Clínica',
      'FEA Psiquiatría',
      'FEA Radio Farmacia',
      'FEA Radiodiagnóstico',
      'FEA Radiofísica Hospitalaria',
      'FEA Reumatología',
      'FEA Urología',
      'Medicina de recursos avanzados de cuidados paliativos',
      'Médico/a de Admisión y Documentación Clínica',
      'Medico/a del Trabajo',
      'Médico/a Familia',
      'Odonto-estomatólogo/a de Atención Primaria',
      'Pediatra de Atención Primaria',
      'Epidemiólogo/a Atención Primaria',
      'Farmacéutico Atención Primaria',
      'Tecnico/a Superior en Nutricion y Control de Alimentos',
      'Médico/a de Familia en Unidades de Urgencia Hospitalaria / Servicios de Cuidados Críticos y Urgencias (SCCU)',
      'Veterinario/a',
    ],
  ),
  GroupSection(
    title: 'A2 Sanitario',
    groupNames: [
      'Enfermero/a',
      'Enfermero/a Especialista en Enfermería del Trabajo',
      'Enfermero/a Especialista en Enfermería de Salud Mental',
      'Enfermero/a Especialista en Enfermería Obstétrico-Ginecológica (Matrón/a)',
      'Enfermero/a Especialista en Enfermería familiar y comunitaria',
      'Enfermero/a Especialista en Enfermería Pediátrica',
      'Fisioterapeuta',
      'Logopeda',
      'Podólogo/a',
      'Terapeuta Ocupacional',
    ],
  ),
  GroupSection(
    title: 'A1 GyS',
    groupNames: [
      'Ingeniero/a Superior',
      'Técnico/a Función Administrativa',
      'Técnico/a Gestión Documental, Biblioteca y Archivo',
      'Téc. Salud Educación para la Salud y Participación Comunitaria',
      'Téc. Salud Sanidad Ambiental',
    ],
  ),
  GroupSection(
    title: 'A2 GyS',
    groupNames: [
      'Ingeniero/a Técnico/a',
      'Técnico/a Medio Función Administrativa',
      'Técnico/a de Promoción en Donación de Sangre',
      'Técnico/a Superior en Prevención de Riesgos Laborales-Ergonomía y Psicosociología Aplicada',
      'Técnico/a Superior en Prevención de Riesgos Laborales-Higiene Industrial',
      'Técnico/a Superior en Prevención de Riesgos Laborales-Seguridad en el Trabajo',
      'Trabajador/a Social',
    ],
  ),
  GroupSection(
    title: 'C1 Sanitario',
    groupNames: [
      'Técnico/a Especialista en Anatomía Patológica',
      'Técnico/a Especialista Dietética y Nutrición',
      'Técnico/a Especialista en Documentación Sanitaria',
      'Técnico/a Especialista en Laboratorio',
      'Técnico/a Especialista en Medicina Nuclear',
      'Técnico/a Especialista en Radiodiagnóstico',
      'Técnico/a Especialista en Radioterapia',
    ],
  ),
  GroupSection(
    title: 'C2 Sanitario',
    groupNames: [
      'Técnico/a en Cuidados Auxiliares de Enfermería',
      'Técnico/a en Farmacia',
    ],
  ),
  GroupSection(
    title: 'C1 GyS',
    groupNames: [
      'Administrativo/a',
      'Técnico/a Especialista en Informática',
      'Técnico/a Superior en Alojamiento',
      'Técnico/a Especialista en Mantenimiento de Edificios e Instalaciones Industriales',
      'Técnico/a Especialista en Electromedicina',
      'Técnico/a Intermedio/a en Prevención de Riesgos Laborales',
    ],
  ),
  GroupSection(
    title: 'C2 GyS',
    groupNames: [
      'Auxiliar Administrativo/a',
      'Celador/a Conductor/a',
      'Cocinero/a',
      'Personal de Oficio Costurero/a',
      'Monitor',
      'Personal de oficio Peluquero/a',
      'Telefonista',
      'Técnico/a de Mantenimiento Acabados de Construcción',
      'Técnico/a de Mantenimiento de Madera y Mueble',
      'Técnico/a de Mantenimiento Obras de Albañilería',
    ],
  ),
  GroupSection(
    title: 'Grupo E',
    groupNames: [
      'Celador/a',
      'Limpiador/a',
      'Personal Lavandería - Planchado',
      'Peón',
      'Pinche',
    ],
  ),
];

/// Devuelve el título de la sección de un grupo, o 'Otros' si no encaja.
String sectionOf(Group g) {
  var key = normalizeTerm(g.name);
  final alias = _aliasByKey[key];
  if (alias != null) key = normalizeTerm(alias);
  for (final s in groupSections) {
    for (final n in s.groupNames) {
      if (normalizeTerm(n) == key) return s.title;
    }
  }
  return 'Otros';
}

/// Agrupa los grupos por sección, en el orden de groupSections y con 'Otros'
/// al final si hay alguno. No incluye la entrada "Todas las categorías":
/// esa la añade cada pantalla si quiere mostrarla.
Map<String, List<Group>> groupBySection(List<Group> groups) {
  final out = <String, List<Group>>{};
  for (final s in groupSections) {
    out[s.title] = <Group>[];
  }
  for (final g in groups) {
    final t = sectionOf(g);
    out.putIfAbsent(t, () => <Group>[]).add(g);
  }
  out.removeWhere((_, v) => v.isEmpty);
  return out;
}
