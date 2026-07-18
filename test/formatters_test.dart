import 'package:finapp/core/formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatCop', () {
    test('separa miles con punto y sin decimales', () {
      expect(formatCop(0), r'$ 0');
      expect(formatCop(950), r'$ 950');
      expect(formatCop(85000), r'$ 85.000');
      expect(formatCop(1250000), r'$ 1.250.000');
    });

    test('negativos con signo −', () {
      expect(formatCop(-12000), '−\$ 12.000');
    });

    test('con signo explícito', () {
      expect(formatCopSigned(50000, isIncome: true), '+\$ 50.000');
      expect(formatCopSigned(50000, isIncome: false), '−\$ 50.000');
    });
  });

  group('formatCopCompact', () {
    test('miles y millones', () {
      expect(formatCopCompact(850), '850');
      expect(formatCopCompact(85000), '85 k');
      expect(formatCopCompact(1500000), '1,5 M');
      expect(formatCopCompact(3000000), '3 M');
    });
  });

  group('CopInputFormatter', () {
    TextEditingValue fmt(String text) => CopInputFormatter().formatEditUpdate(
          TextEditingValue.empty,
          TextEditingValue(text: text),
        );

    test('formatea miles en vivo', () {
      expect(fmt('1250000').text, '1.250.000');
      expect(fmt('85000').text, '85.000');
      expect(fmt('7').text, '7');
    });

    test('ignora caracteres no numéricos y ceros a la izquierda', () {
      expect(fmt('12a5.000').text, '125.000');
      expect(fmt('007').text, '7');
      expect(fmt('abc').text, '');
    });

    test('parseCopInput invierte el formato', () {
      expect(parseCopInput('1.250.000'), 1250000);
      expect(parseCopInput(''), 0);
    });
  });
}
