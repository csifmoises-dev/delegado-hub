// lib/features/groups/group_renames.dart
import 'group_terms.dart';

/// Nombre antiguo de categoría -> nombre actual del censo.
const Map<String, String> _renames = {
  'TCAE': 'Técnico/a en Cuidados Auxiliares de Enfermería',
  'TMEI':
      'Técnico/a Especialista en Mantenimiento de Edificios e Instalaciones Industriales',
  'TEC. MANTENIMIENTO':
      'Técnico/a Especialista en Mantenimiento de Edificios e Instalaciones Industriales',
  'Médico/a de Familia': 'Médico/a Familia',
  'MEDICO DE FAMILIA': 'Médico/a Familia',
  'Farmacéutico/a de Atención Primaria': 'Farmacéutico Atención Primaria',
  'Epidemiólogo/a de Atención Primaria': 'Epidemiólogo/a Atención Primaria',
  'Enfermero/a Especialista en Salud Mental':
      'Enfermero/a Especialista en Enfermería de Salud Mental',
  'Enfermero/a Especialista Obstétrico-Ginecológica (Matrón/a)':
      'Enfermero/a Especialista en Enfermería Obstétrico-Ginecológica (Matrón/a)',
  'Enfermero/a Especialista Familiar y Comunitaria':
      'Enfermero/a Especialista en Enfermería familiar y comunitaria',
  'Enfermero/a Especialista Pediátrica':
      'Enfermero/a Especialista en Enfermería Pediátrica',
  'Técnico/a Superior PRL - Ergonomía y Psicosociología Aplicada':
      'Técnico/a Superior en Prevención de Riesgos Laborales-Ergonomía y Psicosociología Aplicada',
  'Técnico/a Superior PRL - Higiene Industrial':
      'Técnico/a Superior en Prevención de Riesgos Laborales-Higiene Industrial',
  'Técnico/a Superior PRL - Seguridad en el Trabajo':
      'Técnico/a Superior en Prevención de Riesgos Laborales-Seguridad en el Trabajo',
  'Técnico/a Intermedio/a en PRL':
      'Técnico/a Intermedio/a en Prevención de Riesgos Laborales',
};

final Map<String, String> _byKey = {
  for (final e in _renames.entries) normalizeTerm(e.key): e.value,
};

/// Traduce nombres antiguos y quita duplicados.
List<String> renameCategories(List<String> cats) {
  final seen = <String>{};
  final out = <String>[];
  for (final c in cats) {
    final n = _byKey[normalizeTerm(c)] ?? c;
    if (seen.add(normalizeTerm(n))) out.add(n);
  }
  return out;
}