import 'package:delegado_hub/features/census/censo_sync.dart';
import 'package:delegado_hub/features/census/census_person.dart';
import 'package:flutter_test/flutter_test.dart';

CensusPerson _p(int row, Map<String, String> v) =>
    CensusPerson(row: row, values: v);

SyncRow _r(String name, String dni, String tel, String center, String co) =>
    SyncRow(name: name, dni: dni, phone: tel, center: center, company: co);

void main() {
  test('reconoce centros del AGS Sur con variantes', () {
    expect(centroEsAgsSur('H.VALME'), isTrue);
    expect(centroEsAgsSur('HOSPITAL VALME'), isTrue);
    expect(centroEsAgsSur('DOS HERMANAS - C.S. Dª MERCEDES'), isTrue);
    expect(centroEsAgsSur('HARE LEBRIJA'), isTrue);
    expect(centroEsAgsSur('H. VIRGEN DEL ROCIO'), isFalse);
    expect(centroEsAgsSur('HARE ECIJA'), isFalse);
    expect(centroEsAgsSur('DESEMPLEADOS'), isFalse);
    expect(centroEsAgsSur(''), isFalse);
  });

  test('compara, rellena solo lo vacío y reparte las altas', () {
    final ags = [
      _p(1, {
        'DNI': '11111111A',
        'NOMBRE COMPLETO': 'PEREZ LOPEZ, ANA',
        'TELEFONO': '600000001',
        'CENTRO TRABAJO': 'H. VALME',
      }),
      _p(2, {
        'DNI': '',
        'NOMBRE COMPLETO': 'GARCIA RUIZ, LUIS',
        'TELEFONO': '600000002',
        'CENTRO TRABAJO': '',
      }),
      _p(3, {
        'DNI': '33333333C',
        'NOMBRE COMPLETO': 'NO ESTA, PEPE',
        'TELEFONO': '600000003',
        'CENTRO TRABAJO': 'H. VALME',
      }),
    ];
    final gen = [
      _p(1, {
        'DNI': '44444444D',
        'NOMBRE COMPLETO': 'MARTIN SOL, EVA',
        'TELEFONO': '',
        'CENTRO TRABAJO': 'H. MACARENA',
      }),
    ];
    final file = [
      _r('PEREZ LOPEZ, ANA', '11111111A', '600000001', 'H. VALME', 'AREA SUR'),
      _r('GARCIA RUIZ, LUIS', '22222222B', '600000002', 'H.VALME', 'AREA SUR'),
      _r('MARTIN SOL, EVA', '44444444D', '600000004', 'H. VALME', 'AREA SUR'),
      _r('NUEVO UNO, JUAN', '55555555E', '600000005', 'H. VALME', 'AREA SUR'),
      _r(
        'NUEVO DOS, ROSA',
        '66666666F',
        '600000006',
        'H. MACARENA',
        'MACARENA',
      ),
    ];
    final rep = analyzeCensoSync(file, ags, gen);
    expect(rep.agsMissing.map((p) => p.name), ['NO ESTA, PEPE']);
    expect(rep.genMissing, isEmpty);
    expect(rep.dniFills.single.value, '22222222B');
    expect(rep.centerFills.single.value, 'H. VALME');
    expect(rep.phoneFills.single.value, '600000004');
    expect(rep.provinciaEnAgs.length, 1);
    expect(rep.altasAgs.length, 1);
    expect(rep.altasGen.length, 1);
    expect(rep.altasRevisar, isEmpty);
  });
}
