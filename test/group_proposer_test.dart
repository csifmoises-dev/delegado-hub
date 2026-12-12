import 'package:flutter_test/flutter_test.dart';
import 'package:delegado_hub/features/groups/desired_groups.dart';
import 'package:delegado_hub/features/groups/group_model.dart';
import 'package:delegado_hub/features/groups/group_sections.dart';
import 'package:delegado_hub/features/groups/group_terms.dart';
import 'package:delegado_hub/features/inbox/group_proposer.dart';

List<Group> _groups() => [
  for (final e in desiredGroups.entries)
    Group(
      id: e.key,
      name: e.key,
      categories: e.value.isEmpty ? [e.key] : e.value,
      telegramChatId: '-100${e.key.hashCode.abs()}',
    ),
  const Group(id: 'todos', name: 'Todos', telegramChatId: '-100999'),
];

Set<String> _names(String t) => {
  for (final g in proposeGroups(t, _groups())) normalizeTerm(g.name),
};

void main() {
  test('11.12 traslados: laboratorio, electromedicina, monitor', () {
    expect(
      _names(
        'CONCURSO DE TRASLADOS Listados Definitivos Publicada en BOJA resolucion '
        'para la provision de plazas basicas vacantes de: Tecnico/a Especialista '
        'en Laboratorio Tecnico/a Especialista en Electromedicina Monitor/a '
        'Las personas adjudicatarias cesaran en su plaza dentro de 3 dias habiles '
        'Area de Salud Servicio de Salud de destino servicio activo.',
      ),
      {
        'tecnico/a especialista en laboratorio',
        'tecnico/a especialista en electromedicina',
        'monitor',
      },
    );
  });

  test('09.12 traslados: epidemiologo, enfermeria trabajo y salud mental, sanidad ambiental', () {
    expect(
      _names(
        'CONCURSO DE TRASLADOS Listados Definitivos plazas basicas vacantes de: '
        'Epidemiologo/a de Atencion Primaria Enfermero/a Especialista en '
        'Enfermeria del Trabajo Enfermero/a Especialista en Enfermeria de Salud '
        'Mental Tecnico/a de Salud en Sanidad Ambiental',
      ),
      {
        'epidemiologo/a atencion primaria',
        'enfermero/a especialista en enfermeria del trabajo',
        'enfermero/a especialista en enfermeria de salud mental',
        'tec. salud sanidad ambiental',
      },
    );
  });

  test('11/12 Tribunal OPE: terapeuta ocupacional', () {
    expect(
      _names(
        'OPE 2025 TRIBUNAL OPE LISTADO DEFINITIVO CONCURSO OPOSICION TERAPEUTA '
        'OCUPACIONAL TURNO LIBRE: Ofertadas 136 plazas. Cupo general: 122 plazas '
        '+ 4 FSS + 13 PI. PROMOCION INTERNA: Se ofertan 21 plazas.',
      ),
      {'terapeuta ocupacional'},
    );
  });

  test('11/12 traslados FEA cirugia general y AP. digestivo', () {
    expect(
      _names(
        'CONCURSO DE TRASLADOS Listados definitivos (pendiente de publicar en '
        'BOJA) FEA CIRUGIA GENERAL Y AP. DIGESTIVO Plazas ofertadas: 78. '
        'Solicitudes: 125. Se aprueba el listado definitivo',
      ),
      {'fea cirugia general y aparato digestivo'},
    );
  });

  test('11/12 OPE definitivas Monitor (sin falso Administrativo)', () {
    expect(
      _names(
        'OPE 2022 - 2023 - 2024 Listas definitivas Concurso-Oposicion Publicada '
        'en BOJA la Resolucion por la que se aprueban las listas definitivas de '
        'personas aspirantes que superan el concurso-oposicion, sistemas de '
        'acceso libre y promocion interna de las siguientes categorias: Monitor/a '
        'Contra la presente resolucion, que agota la via administrativa se podra '
        'interponer recurso potestativo de reposicion o directamente recurso '
        'contencioso-administrativo en el plazo de dos meses',
      ),
      {'monitor'},
    );
  });

  test('11/12 OPE provisionales Pinche', () {
    expect(
      _names(
        'OPE 2022 - 2023 - 2024 Listas Provisionales Concurso-Oposicion '
        'sistemasde acceso libre y promocion interna de: Pinche Plazo de '
        'alegaciones: 15 dias habiles',
      ),
      {'pinche'},
    );
  });

  test('10.12 traslados: medicina nuclear, inmunologia, farmacia', () {
    expect(
      _names(
        'CONCURSO DE TRASLADOS Listados Definitivos plazas basicas vacantes de: '
        'FEA Medicina Nuclear FEA Inmunologia Tecnico/a en Farmacia',
      ),
      {'fea medicina nuclear', 'fea inmunologia', 'tecnico/a en farmacia'},
    );
  });

  test('04.12 traslados: dermatologia, radioterapia, radiodiagnostico', () {
    expect(
      _names(
        'CONCURSO DE TRASLADOS Listados Definitivos plazas basicas vacantes de: '
        'FEA Dermatologia Medico Quirurgica y Venereologia Tecnico/a '
        'Especialista en Radioterapia Tecnico/a Especialista en Radiodiagnostico',
      ),
      {
        'fea dermatologia medico quirurgica y venerologia',
        'tecnico/a especialista en radioterapia',
        'tecnico/a especialista en radiodiagnostico',
      },
    );
  });

  test('Celador/a Conductor/a no activa Celador/a', () {
    expect(
      _names('Listados definitivos Celador/a Conductor/a'),
      {'celador/a conductor/a'},
    );
  });

  test('VIH y sida: general, solo TODOS, seguro', () {
    final p = proposeFor(
      'VIH y sida CSIF CONTIGO SI SANIDAD El VIH es el virus de la '
      'inmunodeficiencia humana. En la extraccion avisa a enfermeria. Ninguna '
      'discrepancia justifica amenazar o agredir a ningun profesional de enfermeria.',
      _groups(),
    );
    expect(p.kind, ProposalKind.general);
    expect(p.safe, isTrue);
    expect({for (final g in p.groups) g.id}, {'todos'});
  });

  test('Permisos 061: general, solo TODOS, seguro', () {
    final p = proposeFor(
      'NUEVOS PERMISOS LABORALES DEL 061 Duelo Acompanamiento en la ayuda para '
      'morir Nacimiento, adopcion y acogimiento Adaptacion y reduccion de '
      'jornada por cuidado de familiares Cuidado de hijo con cancer o '
      'enfermedad grave Entrada en vigor general: 26 de noviembre de 2026',
      _groups(),
    );
    expect(p.kind, ProposalKind.general);
    expect(p.safe, isTrue);
    expect({for (final g in p.groups) g.id}, {'todos'});
  });

  test('Bolsa SAS A1 y A2 sanitarios: categorias de esas dos secciones', () {
    final all = _groups();
    final p = proposeFor(
      'CSIF INFORMA BOLSA SAS La incidencia que se habia detectado en el '
      'Autobaremo de Bolsa de A1 y A2 sanitarios, por la cual se incluia de '
      'oficio el titulo exigido para el acceso en el apartado Otras '
      'Titulaciones ya ha sido resuelta. Es necesario que cada persona '
      'candidata realice un nuevo Autobaremo y no utilice el borrador previo.',
      all,
    );
    final esperados = {
      for (final g in all)
        if (const ['A1 Sanitario', 'A2 Sanitario'].contains(sectionOf(g))) g.id,
    };
    expect(p.kind, ProposalKind.colectivo);
    expect(p.safe, isTrue);
    expect(esperados, isNotEmpty);
    expect({for (final g in p.groups) g.id}, esperados);
  });

  test('Maestro/a Industrial: sin grupo, no se envia a TODOS', () {
    final p = proposeFor(
      'CONCURSO DE TRASLADOS Listados definitivos (pendiente de publicar en '
      'BOJA) MAESTRO/A INDUSTRIAL (JF. EQUIPO) Plazas ofertadas: 4. '
      'Solicitudes: 2.',
      _groups(),
    );
    expect(p.kind, ProposalKind.none);
    expect(p.groups, isEmpty);
  });
}