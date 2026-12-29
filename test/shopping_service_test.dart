import 'package:flutter_test/flutter_test.dart';
import 'package:chompclock/services/shopping_service.dart';

void main() {
  group('Validação de compras', () {
    test('aceita valores com vírgula e até três casas decimais', () {
      expect(ComprasValidacao.quantidade('1,5'), 1.5);
      expect(ComprasValidacao.quantidade('0.125'), 0.125);
      expect(ComprasValidacao.quantidade('12'), 12.0);
    });

    test('recusa quantidades inválidas', () {
      for (final entrada in ['0', '-1', 'abc', '1,1234', '10000000', '']) {
        expect(() => ComprasValidacao.quantidade(entrada), throwsFormatException);
      }
    });

    test('valida títulos e nomes', () {
      expect(ComprasValidacao.validarTitulo('  Compras da semana  '),
          'Compras da semana');
      expect(ComprasValidacao.validarNome('  Maçãs  '), 'Maçãs');
      expect(() => ComprasValidacao.validarTitulo('a'), throwsFormatException);
      expect(() => ComprasValidacao.validarNome(' '), throwsFormatException);
    });
  });

  test('converte um artigo de compras do Supabase', () {
    final artigo = ArtigoCompraRemoto.fromJson({
      'id_item_lista': 4,
      'id_lista': 2,
      'id_produto': 11,
      'quantidade': '1.500',
      'comprado': false,
      'produtos': {
        'nome': 'Maçãs',
        'id_categoria': 3,
        'unidade_medida': 'kg',
      },
    });
    expect(artigo.nome, 'Maçãs');
    expect(artigo.quantidade, 1.5);
    expect(artigo.unidade, 'kg');
    expect(artigo.comprado, false);
  });
}
