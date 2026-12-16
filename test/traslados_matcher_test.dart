import 'package:flutter_test/flutter_test.dart';
import 'package:delegado_hub/features/census/census_person.dart';
import 'package:delegado_hub/features/census/traslados_matcher.dart';

CensusPerson _p(int row, String dni, String name, String center) =>
    CensusPerson(
      row: row,
      values: {
        CensusKeys.dni: dni,
        CensusKeys.name: name,
        CensusKeys.center: center,
      },
    );

TrasladoRow _r(String dni4, String name, String code) => TrasladoRow(
  sheet: 'Celador-a',
  dni4: dni4,
  name: name,
  code: code,
  destName: 'DESTINO $code',
);

void main() {
  test('dniWindow', () {
    expect(dniWindow('***3336**')!.off, 3);
    expect(dniWindow('****9533*')!.off, 4);
    expect(dniWindow('****9533*')!.d4, '9533');
    expect(dniWindow('12345'), isNull);
  });
  test('dniMiddle', () {
    expect(dniMiddle('***3336**'), '3336');
    expect(dniMiddle('12333365A'), '3336');
    expect(dniMiddle('X1234567L'), '3456');
    expect(dniMiddle('1234'), isNull);
  });

  test('nameMatch', () {
    expect(
      nameMatch(
        'AGUILERA CRIADO, CARMEN VANESA',
        'Aguilera Criado, Carmen Vanesa',
      ),
      2,
    );
    expect(
      nameMatch(
        'CARMEN VANESA AGUILERA CRIADO',
        'AGUILERA CRIADO, CARMEN VANESA',
      ),
      2,
    );
    expect(
      nameMatch('AGUILERA CRIADO, CARMEN', 'AGUILERA CRIADO, CARMEN VANESA'),
      1,
    );
    expect(nameMatch('LOPEZ GIL, MARIA', 'PEREZ RUIZ, JUAN'), 0);
  });

  test('casos', () {
    final ags = [_p(2, '12333365A', 'AGUILERA CRIADO, CARMEN', 'H. VALME')];
    final gen = [
      _p(2, '12333365A', 'AGUILERA CRIADO, CARMEN', 'H. VALME'),
      _p(3, '55505741B', 'ALCAIDE MORALES, JOSE MARIA', 'H. MACARENA'),
      _p(4, '77799991C', 'RUIZ PEREZ, ANA', 'H. MACARENA'),
    ];
    final rep = analyzeTraslados(
      [
        _r('3336', 'AGUILERA CRIADO, CARMEN VANESA', '1002'),
        _r('0574', 'ALCAIDE MORALES, JOSE MARIA', '8925'),
        _r('9999', 'RUIZ PEREZ, ANA', '3920'),
        _r('0000', 'NADIE, NADIE', '8925'),
        _r('3336', 'OTRA PERSONA, DISTINTA', '8925'),
      ],
      ags,
      gen,
    );
    expect(rep.hits.map((h) => h.kind).toList(), [
      TrasladoKind.agsAProvincia,
      TrasladoKind.provAAgs,
      TrasladoKind.provAProvincia,
    ]);
    expect(rep.hits.first.partial, isTrue);
    expect(rep.notFound, 2);
  });
}
