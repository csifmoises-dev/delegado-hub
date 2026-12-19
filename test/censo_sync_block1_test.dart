import 'package:delegado_hub/features/census/censo_sync.dart';
import 'package:delegado_hub/features/census/census_person.dart';
import 'package:flutter_test/flutter_test.dart';

CensusPerson _p(int row, Map<String, String> v) =>
    CensusPerson(row: row, values: v);

SyncRow _r(String name, String dni, String tel, String center, String co) =>
    SyncRow(name: name, dni: dni, phone: tel, center: center, company: co);

void main() {
  test('ausentes: separa posibles y no evaluables; jubilados; mismo nombre', () {
    final ags = [
      _p(1, {
        'DNI': '11111111A',
        'NOMBRE COMPLETO': 'PEREZ LOPEZ, ANA',
        'TELEFONO': '600000001',
        'CENTRO TRABAJO': 'H. VALME',
        'FECHA ALTA': '01/10/2026',
      }),
      _p(2, {
        'DNI': '22222222B',
        'NOMBRE COMPLETO': 'RUIZ SOL, LUIS',
        'TELEFONO': '600000002',
        'CENTRO TRABAJO': 'H. VALME',
        'FECHA ALTA': '14/12/2026',
      }),
      _p(3, {
        'DNI': '33333333C',
        'NOMBRE COMPLETO': 'NADIE VIO, PEPE',
        'TELEFONO': '600000003',
        'CENTRO TRABAJO': 'H. VALME',
      }),
    ];
    final gen = [
      _p(1, {
        'DNI': '11111111A',
        'NOMBRE COMPLETO': 'PEREZ LOPEZ, ANA',
        'TELEFONO': '600000001',
      }),
      _p(2, {
        'DNI': '22222222B',
        'NOMBRE COMPLETO': 'RUIZ SOL, LUIS',
        'TELEFONO': '600000002',
      }),
      _p(3, {
        'DNI': '44444444D',
        'NOMBRE COMPLETO': 'MARTIN SOL, EVA',
        'TELEFONO': '600000004',
      }),
    ];
    final file = [
      _r('MARTIN SOL, EVA', '44444444D', '600000004', 'H. MACARENA', 'MACARENA'),
      _r('SOL MARTIN, EVA', '99999999Z', '600000009', 'H. MACARENA', 'MACARENA'),
      _r('JUB UNO, ANA', '55555555E', '600000005', 'H. VALME', 'SANIDAD JUBILADOS'),
      _r(
        'MIXTO DOS, ROSA',
        '66666666F',
        '600000006',
        'H. VALME',
        'SANIDAD PARADOS/ JUBILADOS',
      ),
    ];
    final rep = analyzeCensoSync(file, ags, gen);
    expect(rep.agsMissing.length, 3);
    expect(rep.agsPosibles.map((p) => p.name), ['PEREZ LOPEZ, ANA']);
    expect(rep.agsNoEval.map((p) => p.name), [
      'RUIZ SOL, LUIS',
      'NADIE VIO, PEPE',
    ]);
    expect(rep.altasJub.map((r) => r.name), ['JUB UNO, ANA']);
    expect(rep.altasAgs.map((r) => r.name), ['MIXTO DOS, ROSA']);
    expect(rep.mismoNombre.length, 1);
    expect(rep.mismoNombre.single.contains('99999999Z'), isTrue);
  });
}