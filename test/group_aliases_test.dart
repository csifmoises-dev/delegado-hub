// test/group_aliases_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:delegado_hub/features/groups/group_model.dart';
import 'package:delegado_hub/features/groups/group_sections.dart';
import 'package:delegado_hub/features/groups/group_terms.dart';
import 'package:delegado_hub/features/inbox/group_proposer.dart';

List<Group> _groups() {
  final out = <Group>[];
  var n = 0;
  for (final s in groupSections) {
    for (final name in s.groupNames) {
      n++;
      out.add(Group(id: 'g$n', name: name, categories: [name], telegramChatId: '-100$n'));
    }
  }
  return out;
}

void main() {
  final groups = _groups();
  Set<String> names(String t) => {for (final g in proposeFor(t, groups).groups) g.name};

  test('todas las claves de nombres cortos corresponden a un grupo real', () {
    final real = {for (final g in groups) normalizeTerm(g.name)};
    final sobran = [for (final k in extraAliasKeys) if (!real.contains(k)) k];
    expect(sobran, isEmpty, reason: 'Claves sin grupo: $sobran');
  });

  test('nombres cortos', () {
    expect(names('Plazas de FEA Cirugía General'), {'FEA Cirugía General y Aparato Digestivo'});
    expect(names('Concurso de Rehabilitación'), {'FEA Medicina Física y Rehabilitación'});
    expect(names('Concurso de Traumatología'), {'FEA Cirugía Ortopédica y Traumatología'});
    expect(names('Plazas de Psicólogo/a'), {'FEA Psicología Clínica'});
    expect(names('Plazas de Pediatra'), {'Pediatra de Atención Primaria'});
    expect(names('Plazas de Técnico/a de Laboratorio'), {'Técnico/a Especialista en Laboratorio'});
    expect(names('Plazas de Farmacéutico/a de AP'), {'Farmacéutico Atención Primaria'});
    expect(names('Plazas de Matrona'), {'Enfermero/a Especialista en Enfermería Obstétrico-Ginecológica (Matrón/a)'});
    expect(names('Plazas de Técnico/a de Sanidad Ambiental'), {'Téc. Salud Sanidad Ambiental'});
  });

  test('FEA Urologia y los articulos no rompen nada', () {
    expect(names('Listado de las plazas de la Urología'), {'FEA Urología'});
    expect(names('Plazas del Celador/a Conductor/a'), {'Celador/a Conductor/a'});
  });
}