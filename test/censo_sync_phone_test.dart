import 'package:delegado_hub/features/census/censo_sync.dart';
import 'package:delegado_hub/features/census/census_person.dart';
import 'package:flutter_test/flutter_test.dart';

CensusPerson _p(int row, Map<String, String> v) =>
    CensusPerson(row: row, values: v);

SyncRow _r(String name, String dni, String tel, String center, String co) =>
    SyncRow(name: name, dni: dni, phone: tel, center: center, company: co);

void main() {
  test('teléfono igual y nombre parecido: casa y rellena el DNI', () {
    final ags = [
      _p(1, {
        'DNI': '',
        'NOMBRE COMPLETO': 'MARÍA JOSÉ PANAL RODRIGUEZ',
        'TELEFONO': '678834369',
        'CENTRO TRABAJO': 'DESEMPLEADOS',
      }),
      _p(2, {
        'DNI': '',
        'NOMBRE COMPLETO': 'AIDA FERNADEZ CAMPANARIO',
        'TELEFONO': '621208078',
        'CENTRO TRABAJO': 'DESEMPLEADOS',
      }),
    ];
    final file = [
      _r('PANAL RODRIGUEZ, MARIA JOSEFA', '25346173N', '678834369', '', ''),
      _r('FERNANDEZ CAMPANARIO, AIDA', '48881908P', '621208078', '', ''),
    ];
    final rep = analyzeCensoSync(file, ags, []);
    expect(rep.agsMissing, isEmpty);
    expect(rep.dniFills.map((f) => f.value), ['25346173N', '48881908P']);
  });

  test('teléfono compartido con otra persona: no rellena el DNI', () {
    final ags = [
      _p(1, {
        'DNI': '',
        'NOMBRE COMPLETO': 'MARIA JOSE LOPEZ RUIZ',
        'TELEFONO': '600000009',
        'CENTRO TRABAJO': 'H. VALME',
      }),
    ];
    final file = [
      _r('PEREZ GIL, MARIA JOSE', '99999999Z', '600000009', 'H. VALME', ''),
    ];
    final rep = analyzeCensoSync(file, ags, []);
    expect(rep.dniFills, isEmpty);
  });
}