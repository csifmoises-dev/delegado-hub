// test/group_proposer_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:delegado_hub/features/groups/group_model.dart';
import 'package:delegado_hub/features/groups/group_sections.dart';
import 'package:delegado_hub/features/inbox/group_proposer.dart';

List<Group> _groups() {
  final out = <Group>[];
  var n = 0;
  for (final s in groupSections) {
    for (final name in s.groupNames) {
      n++;
      out.add(
        Group(id: 'g$n', name: name, categories: [name], telegramChatId: '-100$n'),
      );
    }
  }
  out.add(const Group(id: 'todos', name: 'TODOS', telegramChatId: '-1009999'));
  return out;
}

const _tail =
    'Las personas adjudicatarias cesarán en su plaza dentro de 3 días hábiles, '
    'contados a partir del 1 de marzo de 2027. La toma de posesión deberá '
    'efectuarse dentro de los 3 días hábiles siguientes al del cese si las '
    'plazas son de la misma Área de Salud; 10 días si son de distinta Área de '
    'Salud; y 1 mes si implica cambio en el Servicio de Salud de destino o '
    'supone el reingreso al servicio activo.';

const _c0912 =
    '09.12.26 CONCURSO DE TRASLADOS Listados Definitivos Publicada en BOJA '
    'resolución para la provisión de plazas básicas vacantes de: '
    '• Epidemiólogo/a de Atención Primaria '
    '• Enfermero/a Especialista en Enfermería del Trabajo '
    '• Enfermero/a Especialista en Enfermería de Salud Mental '
    '• Técnico/a de Salud en Sanidad Ambiental $_tail';

const _c0412 =
    '04.12.26 CONCURSO DE TRASLADOS Listados Definitivos Publicada en BOJA '
    'resolución para la provisión de plazas básicas vacantes de: '
    '• FEA Dermatología Médico Quirúrgica y Venereología '
    '• Técnico/a Especialista en Radioterapia '
    '• Técnico/a Especialista en Radiodiagnóstico $_tail';

// Reconstruido a partir de la descripción (cartel 11.12.26).
const _c1112 =
    '11.12.26 CONCURSO DE TRASLADOS Listados Definitivos Publicada en BOJA '
    'resolución para la provisión de plazas básicas vacantes de: '
    '• Técnico/a Especialista en Laboratorio '
    '• Técnico/a Especialista en Electromedicina • Monitor/a $_tail';

const _bolsa =
    '03/12/2026 CSIF INFORMA BOLSA SAS La incidencia que se había detectado '
    'en el Autobaremo de Bolsa de A1 y A2 sanitarios, por la cual se incluía '
    'de oficio el título exigido para el acceso en el apartado Otras '
    'Titulaciones ya ha sido resuelta. Es necesario que cada persona '
    'candidata realice un nuevo Autobaremo y no utilice el borrador previo. '
    '¡Descarga nuestra App! iOS Pincha aquí Android Pincha aquí';

const _permisos =
    'NUEVOS PERMISOS LABORALES DEL 061 01. Duelo (Sustituye al permiso por '
    'fallecimiento) 10 días laborables por fallecimiento de cónyuge, pareja '
    'de hecho o familiar de 1.º grado de consanguinidad. 02. Acompañamiento '
    'en la ayuda para morir 03. Nacimiento, adopción y acogimiento 20 '
    'semanas para cada progenitor 04. Adaptación y reducción de jornada por '
    'cuidado de familiares 05. Cuidado de hijo con cáncer o enfermedad '
    'grave Entrada en vigor general: 26 de noviembre de 2026';

void main() {
  final groups = _groups();
  Set<String> names(Proposal p) => {for (final g in p.groups) g.name};

  test('cartel 09.12.26: 4 grupos exactos', () {
    final p = proposeFor(_c0912, groups);
    expect(p.kind, ProposalKind.categories);
    expect(p.safe, isTrue, reason: p.note);
    expect(names(p), {
      'Epidemiólogo/a Atención Primaria',
      'Enfermero/a Especialista en Enfermería del Trabajo',
      'Enfermero/a Especialista en Enfermería de Salud Mental',
      'Téc. Salud Sanidad Ambiental',
    });
  });

  test('cartel 04.12.26: dermatologia, radioterapia y radiodiagnostico', () {
    final p = proposeFor(_c0412, groups);
    expect(p.safe, isTrue, reason: p.note);
    expect(names(p), {
      'FEA Dermatología Médico Quirúrgica y Venerología',
      'Técnico/a Especialista en Radioterapia',
      'Técnico/a Especialista en Radiodiagnóstico',
    });
  });

  test('cartel 11.12.26: laboratorio, electromedicina y monitor', () {
    final p = proposeFor(_c1112, groups);
    expect(p.safe, isTrue, reason: p.note);
    expect(names(p), {
      'Técnico/a Especialista en Laboratorio',
      'Técnico/a Especialista en Electromedicina',
      'Monitor',
    });
  });

  test('bolsa A1 y A2 sanitarios: todas las categorias de las dos secciones', () {
    final p = proposeFor(_bolsa, groups);
    expect(p.kind, ProposalKind.colectivo);
    expect(p.safe, isTrue, reason: p.note);
    final esperado = {
      for (final g in groups)
        if (const ['A1 Sanitario', 'A2 Sanitario'].contains(sectionOf(g))) g.name,
    };
    expect(names(p), esperado);
  });

  test('permisos 061: aviso general a todas las categorias, sin repetir', () {
    final p = proposeFor(_permisos, groups);
    expect(p.kind, ProposalKind.general);
    expect(p.safe, isTrue, reason: p.note);
    expect(names(p), {
      for (final g in groups)
        if (!g.coversAll) g.name,
    });
    expect(names(p), isNot(contains('TODOS')));
  });
  test('traslados sin categorias: no se propone nada', () {
    const t = 'CONCURSO DE TRASLADOS Listados Definitivos Publicada en BOJA';
    final p = proposeFor(t, groups);
    expect(p.kind, ProposalKind.none);
    expect(p.safe, isFalse);
    expect(proposeGroups(t, groups), isEmpty);
  });
  test('categoria reconocida + otra sin reconocer: se propone y avisa', () {
    const t =
        'Concurso de traslados plazas de Técnico/a Especialista en Laboratorio '
        'y Técnico/a Superior en Pesca';
    final p = proposeFor(t, groups);
    expect(names(p), contains('Técnico/a Especialista en Laboratorio'));
    expect(p.safe, isTrue);
    expect(p.doubts, isNotEmpty);
    expect(p.note, contains('Sin reconocer'));
    expect(proposeGroups(t, groups), isNotEmpty);
  });

  test('Celador/a Conductor/a no activa Celador/a', () {
    final p = proposeFor('Celador/a Conductor/a', groups);
    expect(names(p), {'Celador/a Conductor/a'});
  });

  test('seis categorias en un cartel, sin limite', () {
    const t =
        'Concurso: Enfermero/a, Fisioterapeuta, Logopeda, Podólogo/a, '
        'Terapeuta Ocupacional, TCAE';
    final p = proposeFor(t, groups);
    expect(p.safe, isTrue, reason: p.note);
    expect(names(p), {
      'Enfermero/a',
      'Fisioterapeuta',
      'Logopeda',
      'Podólogo/a',
      'Terapeuta Ocupacional',
      'Técnico/a en Cuidados Auxiliares de Enfermería',
    });
  });

  test('cartel FEA Urologia: no se cuela Administrativo/a por el texto legal', () {
    const t =
        '11/12/26 CONCURSO DE TRASLADOS Listados definitivos (pendiente de '
        'publicar en BOJA) FEA UROLOGÍA Plazas ofertadas: 59. Solicitudes: 50. '
        'Excluidos/as: 2 personas, por motivo E10 (desistimiento). '
        'La comisión de traslados, de esta categoría, no llegó a publicar la '
        'resolución de aprobación de listado definitivo, porque se dio cuenta '
        'de un error administrativo: había una persona que se veía como '
        'excluida, por causa E06-E07 y realmente no era así. '
        'Se aprueba el listado definitivo';
    final p = proposeFor(t, groups);
    expect(p.safe, isTrue, reason: p.note);
    expect(names(p), {'FEA Urología'});
  });

  test('Auxiliar Administrativo/a y Administrativo/a se separan', () {
    final solo = proposeFor('Plazas de Auxiliar Administrativo/a', groups);
    expect(names(solo), {'Auxiliar Administrativo/a'});
    final ambos = proposeFor(
      'Plazas de Auxiliar Administrativo/a y Administrativo/a',
      groups,
    );
    expect(names(ambos), {'Auxiliar Administrativo/a', 'Administrativo/a'});
  });

  test('error administrativo solo: no propone Administrativo/a', () {
    final p = proposeFor('Concurso de traslados por un error administrativo', groups);
    expect(names(p), isNot(contains('Administrativo/a')));
  });

  test('bolsa leida por la web ("A!" por A1): A1 y A2 sanitarios', () {
    const t =
        'CSIF INFORMA BOLSA SAS La incidencia detectada en el Autobaremo de '
        'Bolsa de A! y A2 sanitarios, por la cual se incluia de oficio el titulo';
    final p = proposeFor(t, groups);
    expect(p.kind, ProposalKind.colectivo);
    expect(p.safe, isTrue, reason: p.note);
    final esperado = {
      for (final g in groups)
        if (const ['A1 Sanitario', 'A2 Sanitario'].contains(sectionOf(g))) g.name,
    };
    expect(names(p), esperado);
  });

  test('colectivo con un nivel colgando: no es seguro', () {
    const t = 'Bolsa de Autobaremo y A2 sanitarios';
    final p = proposeFor(t, groups);
    expect(p.safe, isFalse);
    expect(proposeGroups(t, groups), isEmpty);
  });

  test('plurales y abreviaturas', () {
    final p = proposeFor('Técnicos/as Especialistas en Laboratorio y celadores', groups);
    expect(names(p), contains('Técnico/a Especialista en Laboratorio'));
    expect(names(p), contains('Celador/a'));
  });

  test('cartel 09.12.26 leido por Android ("/a" como "la"): 4 grupos', () {
    const t =
        '09.12.26 CONCURSO DE TRASLADOS CSIF Andalucía Sanidad Listados '
        'Definitivos Publicada en BOJA resolución para la provisión de plazas '
        'básicas vacantes de: Epidemiólogola de Atención Primaria Enfermero/a '
        'Especialista en Enfermería del Trabajo Enfermerola Especialista en '
        'Enfermería de Salud Mental Técnicola de Salud en Sanidad Ambiental '
        'Las personas adjudicatarias cesarán en su plaza dentro de 3 días hábiles.';
    final p = proposeFor(t, groups);
    expect(p.safe, isTrue, reason: p.note);
    expect(names(p), {
      'Epidemiólogo/a Atención Primaria',
      'Enfermero/a Especialista en Enfermería del Trabajo',
      'Enfermero/a Especialista en Enfermería de Salud Mental',
      'Téc. Salud Sanidad Ambiental',
    });
  });

  test('cartel 11.12.26 leido por Android: Técnicola y Monitorla', () {
    const t =
        '11.12.26 CONCURSO DE TRASLADOS CSIF Listados Definitivos Andalucía '
        'Sanidad Publicada en BOJA resolución para la provisión de plazas '
        'básicas vacantes de: Técnicola Especialista en Laboratorio '
        'Técnicola Especialista en Electromedicina Monitorla Las personas '
        'adjudicatarias cesarán en su plaza.';
    final p = proposeFor(t, groups);
    expect(p.safe, isTrue, reason: p.note);
    expect(names(p), {
      'Técnico/a Especialista en Laboratorio',
      'Técnico/a Especialista en Electromedicina',
      'Monitor',
    });
  });}
