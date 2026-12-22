import 'package:flutter_test/flutter_test.dart';
import 'package:delegado_hub/features/census/census_person.dart';
import 'package:delegado_hub/features/census/traslados_matcher.dart';

CensusPerson _p(int row, String dni, String name) => CensusPerson(
  row: row,
  values: {CensusKeys.dni: dni, CensusKeys.name: name},
);

TrasladoRow _r(String dni4, String name) => TrasladoRow(
  sheet: 'Prueba',
  dni4: dni4,
  name: name,
  code: '8925',
  destName: 'H. VALME',
);

void main() {
  // a = plantilla (si [pl]), b = censo. Se comprueba en los dos sentidos.
  void lvl(String a, String b, NameLevel e, {bool pl = false}) {
    expect(
      nameLevel(a, b, aRecortado: pl),
      e,
      reason: '$a <> $b',
    );
    expect(
      nameLevel(b, a, bRecortado: pl),
      e,
      reason: '$b <> $a',
    );
  }

  test('igual: particulas, orden de las partes y abreviaturas', () {
    lvl('DE LOS SANTOS LOPEZ, FCO JAVIER',
        'SANTOS LOPEZ, FRANCISCO JAVIER, DE LOS', NameLevel.igual);
    lvl('DE LOS SANTOS LOPEZ, FCO JAVIER',
        'SANTOS LOPEZ, JAVIER FRANCISCO, DE LOS', NameLevel.dudoso);
    lvl('DE LOS SANTOS CABRERA, M CARMEN',
        'SANTOS CABRERA, MARIA DEL CARMEN', NameLevel.igual);
    lvl('DEL POZO CARRASCO, M ELENA', 'POZO CARRASCO, MARIA ELENA',
        NameLevel.igual);
    lvl('DEL PINO VELASCO, FRANCISCO JAVIER',
        'DEL PINO VELASCO, FCO JAVIER', NameLevel.igual);
    lvl('SANTOS CASADO, MARIA DEL PILAR, DE LOS',
        'DE LOS SANTOS CASADO, MARIA PILAR', NameLevel.igual);
    lvl('DEL BOZ MU\u00D1OZ, CARLOS', 'DEL BOZ MUNOZ, CARLOS', NameLevel.igual);
    lvl('ALI HASSAN, MOHAMMED', 'ALI HASSAN, MOHAMED', NameLevel.igual);
    lvl('AGUILAR AGUILAR, ADELA MARIA', 'AGUILAR AGUILAR, ADELA MARIA',
        NameLevel.igual);
  });

  test('probable: nombre de menos, inicial, errata, MARIA ausente', () {
    lvl('DE BURGOS PEREZ, CARMEN V', 'BURGOS PEREZ, CARMEN VICTORIA',
        NameLevel.probable);
    lvl('AGUILERA CRIADO, CARMEN', 'AGUILERA CRIADO, CARMEN VANESA',
        NameLevel.probable);
    lvl('FERNANDEZ LOPEZ, JUAN', 'FERNANDES LOPEZ, JUAN', NameLevel.probable);
    lvl('ALONSO DURAN, MIRIAN RUTH', 'ALONSO DURAN, MIRIAM RUTH',
        NameLevel.probable);
    lvl('CABRAL ROMERO, PETRA', 'CABRAL ROMERO, PETRI', NameLevel.probable);
    lvl('CANTERLA SEVILLA, MARIA ELENA', 'CANTERLA SEVILLA, ELENA',
        NameLevel.probable);
    lvl('LEDESMA CALLEJON, M CARMEN', 'LEDESMA CALLEJON, CARMEN',
        NameLevel.probable);
    lvl('ROMERO SANCHEZ, ANGELES', 'ROMERO SANCHEZ, MARIA DE LOS ANGELES',
        NameLevel.probable);
  });

  test('recorte del nombre de pila a 10 caracteres (solo plantilla)', () {
    lvl('LEON CEBALLOS, MARIA ISAB', 'LEON CEBALLOS, MARIA ISABEL',
        NameLevel.probable, pl: true);
    lvl('MENA CABEZAS, JOSE ANTON', 'MENA CABEZAS, JOSE ANTONIO',
        NameLevel.probable, pl: true);
    lvl('PEREZ HALCON, MARIA CARM', 'PEREZ HALCON, MARIA DEL CARMEN',
        NameLevel.probable, pl: true);
    // Sin marcar el recorte, ISAB no es ISABEL.
    lvl('LEON CEBALLOS, MARIA ISAB', 'LEON CEBALLOS, MARIA ISABEL',
        NameLevel.no);
    // Nombre completo corriente cortado: solo dudoso.
    lvl('DURAN HIDALGO, ISABEL MAR', 'DURAN HIDALGO, ISABEL MARIA',
        NameLevel.dudoso, pl: true);
    lvl('MATEO RUIZ, MARIA JOSE', 'MATEO RUIZ, MARIA JOSEFA',
        NameLevel.dudoso, pl: true);
    // Un nombre que no mide 10 no es un recorte.
    lvl('ROJAS LUCENA, M JOSEFA', 'ROJAS LUCENA, MARIA JOSE', NameLevel.no,
        pl: true);
    lvl('JARANA BUSTILLOS, PALOMARES', 'JARANA BUSTILLOS, PALOMA',
        NameLevel.no, pl: true);
  });

  test('dudoso: encaja pero no es lo mismo', () {
    lvl('LAVADO GARCIA, ELENA MARIA', 'LAVADO GARCIA, MARIA ELENA',
        NameLevel.dudoso);
    lvl('GONZALEZ GOMEZ, ENCARNACION PILAR',
        'GONZALEZ GOMEZ, PILAR ENCARNACION', NameLevel.dudoso);
    lvl('BILYTSIA, MARIANA', 'BILYTSIA ROMERO, MARIANA', NameLevel.dudoso);
    lvl('RUEDA GILAVER, ELISA', 'RUEDA GILABERT, ELISA ISABEL',
        NameLevel.dudoso);
  });

  test('no: apellidos distintos o en otro orden, nombres sin pareja', () {
    lvl('DE PABLO ROMERO NARANJO, SARA', 'DE SOLAS LLAMAS, DAVID',
        NameLevel.no);
    lvl('DEL PINO GUARINOS, NATALIA', 'DE LA SERNA FITO, MACARENA',
        NameLevel.no);
    lvl('LOPEZ GIL, MARIA', 'PEREZ RUIZ, JUAN', NameLevel.no);
    lvl('GARCIA LOPEZ, ANA', 'GARCIA PEREZ, LUCIA', NameLevel.no);
    lvl('SANTOS LOPEZ, ANA', 'LOPEZ SANTOS, ANA', NameLevel.no);
    lvl('LOPEZ PEREZ, ROSA MARIA', 'LOPEZ LOPEZ, ROSA MARIA', NameLevel.no);
    lvl('LAVADO GARCIA, OLGA', 'LAVADO GARCIA, ELENA MARIA', NameLevel.no);
    lvl('ABELLAN CASTRO, MARIA TERESA', 'ABELLAN CASTRO, JOSE', NameLevel.no);
    lvl('RUIZ SOLER, ANA', 'RUIZ SOLER, ANE', NameLevel.no);
    lvl('RUIZ SOLER, MARIA', 'RUIZ SOLER, MARTA', NameLevel.no);
    lvl('RUIZ SOLER, MANUEL', 'RUIZ SOLER, MANUELA', NameLevel.no);
  });

  test('nameMatch: contrato 0/1/2 (dudoso = 0) y nombres sin coma', () {
    expect(nameMatch('GARCIA LOPEZ, ANA', 'GARCIA PEREZ, LUCIA'), 0);
    expect(nameMatch('LAVADO GARCIA, ELENA MARIA',
        'LAVADO GARCIA, MARIA ELENA'), 0);
    expect(nameMatch('DE BURGOS PEREZ, CARMEN V',
        'BURGOS PEREZ, CARMEN VICTORIA'), 1);
    expect(nameMatch('LEON CEBALLOS, MARIA ISAB',
        'LEON CEBALLOS, MARIA ISABEL', aRecortado: true), 1);
    final antes = nameMatchSinComa;
    expect(nameMatch('PEREZ, ANA', 'ANA PEREZ'), 2);
    expect(nameMatchSinComa, greaterThan(antes));
  });

  test('mismo DNI4, personas distintas: el nombre decide', () {
    final gen = [
      _p(2, '12331799A', 'DE PABLO ROMERO NARANJO, SARA'),
      _p(3, '45631790B', 'DE SOLAS LLAMAS, DAVID'),
    ];
    final rep = analyzeTraslados(
      [
        _r('3179', 'DE SOLAS LLAMAS, DAVID'),
        _r('3379', 'DE PABLO ROMERO NARANJO, SARA'),
      ],
      const [],
      gen,
    );
    expect(rep.hits.length, 1);
    expect(rep.hits.first.person.name, 'DE SOLAS LLAMAS, DAVID');
    expect(rep.notFound, 1);
  });

  test('empate de nivel con mismo DNI4: ambigua', () {
    final gen = [
      _p(2, '12333365A', 'RUIZ SOLER, ANA'),
      _p(3, '99933360B', 'RUIZ SOLER, ANA'),
    ];
    final rep = analyzeTraslados([_r('3336', 'RUIZ SOLER, ANA')], const [], gen);
    expect(rep.hits, isEmpty);
    expect(rep.ambiguous, 1);
  });

  test('igual gana a probable con el mismo DNI4', () {
    final gen = [
      _p(2, '12333365A', 'RUIZ SOLER, ANA ISABEL'),
      _p(3, '99933360B', 'RUIZ SOLER, ANA'),
    ];
    final rep = analyzeTraslados([_r('3336', 'RUIZ SOLER, ANA')], const [], gen);
    expect(rep.hits.length, 1);
    expect(rep.hits.first.person.name, 'RUIZ SOLER, ANA');
    expect(rep.hits.first.partial, isFalse);
  });
}