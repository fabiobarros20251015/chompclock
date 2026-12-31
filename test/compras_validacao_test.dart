import 'package:flutter_test/flutter_test.dart';
import 'package:chompclock/services/shopping_service.dart';

void main() {
  group('Validação de compras', () {
    test('título e nome removem espaços extra nas extremidades', () {
      expect(ComprasValidacao.validarTitulo('  Compras da semana  '),
        'Compras da semana');
      expect(ComprasValidacao.validarNome('  Maçãs  '), 'Maçãs');
    });

    test('não aceita nomes demasiado curtos ou extensos', () {
      expect(() => ComprasValidacao.validarTitulo('A'), throwsFormatException);
      expect(() => ComprasValidacao.validarNome('B'), throwsFormatException);
      expect(() => ComprasValidacao.validarTitulo(List.filled(121, 'x').join()), throwsFormatException);
      expect(() => ComprasValidacao.validarNome(List.filled(151, 'x').join()), throwsFormatException);
    });

    test('aceita quantidades com vírgula e até três casas decimais', () {
      expect(ComprasValidacao.quantidade(' 1,250 '), 1.25);
      expect(ComprasValidacao.quantidade('0.001'), 0.001);
      expect(ComprasValidacao.quantidade('12'), 12.0);
    });

    test('recusa quantidades inválidas, negativas ou excessivas', () {
      for (final txt in ['0', '-1', '1.2345', '1e3', '.5', '10000000', 'NaN']) {
        expect(() => ComprasValidacao.quantidade(txt), throwsFormatException,
          reason: 'Deveria rejeitar: $txt');
      }
    });
  });
}
