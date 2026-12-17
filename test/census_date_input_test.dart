import 'package:delegado_hub/features/census/census_date_input.dart';
import 'package:flutter_test/flutter_test.dart';

TextEditingValue _v(String t) => TextEditingValue(text: t);

void main() {
  final f = DateSlashFormatter();

  test('pone las barras solo', () {
    expect(f.formatEditUpdate(_v(''), _v('10122026')).text, '10/12/2026');
    expect(f.formatEditUpdate(_v('1'), _v('10')).text, '10');
    expect(f.formatEditUpdate(_v('10'), _v('101')).text, '10/1');
    expect(f.formatEditUpdate(_v(''), _v('10/12/2026')).text, '10/12/2026');
    expect(f.formatEditUpdate(_v(''), _v('101220269999')).text, '10/12/2026');
  });

  test('al borrar una barra quita el dígito anterior', () {
    expect(f.formatEditUpdate(_v('10/1'), _v('101')).text, '10');
  });

  test('valida fechas', () {
    expect(isValidEsDate('10/12/2026'), isTrue);
    expect(isValidEsDate('29/02/2028'), isTrue);
    expect(isValidEsDate('31/02/2026'), isFalse);
    expect(isValidEsDate('10/13/2026'), isFalse);
    expect(isValidEsDate('10/12/26'), isFalse);
    expect(isValidEsDate(''), isFalse);
  });
}
