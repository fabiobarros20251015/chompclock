import 'package:flutter_test/flutter_test.dart';
import 'package:chompclock/services/custos_familia_service.dart';
import 'package:chompclock/services/shopping_service.dart';

void main() {
  test('interpreta custos PostgreSQL devolvidos como texto ou número', () {
    final custos = ResumoCustosFamilia.fromJson({
      'valor_registado': '23.40',
      'perda_estimada': 4.25,
      'lotes_com_preco': 3,
      'total_lotes': '5',
    });
    expect(custos.valorRegistado, 23.4);
    expect(custos.perdaEstimada, 4.25);
    expect(custos.lotesComPreco, 3);
    expect(custos.totalLotes, 5);
    expect(ResumoCustosFamilia.euros(4.5), '4,50 €');
  });

  test('interpreta compra associada a um lote do inventário', () {
    final artigo = ArtigoCompraRemoto.fromJson({
      'id_item_lista': 10,
      'id_lista': 2,
      'id_produto': 31,
      'quantidade': '1.500',
      'comprado': true,
      'id_item_inventario': 505,
      'produtos': {
        'nome': 'Maçãs',
        'id_categoria': 3,
        'unidade_medida': 'kg',
      },
    });
    expect(artigo.registadoNoInventario, true);
    expect(artigo.idItemInventario, 505);
  });

  test('uma compra ainda não registada não tem lote associado', () {
    final artigo = ArtigoCompraRemoto.fromJson({
      'id_item_lista': 11,
      'id_lista': 2,
      'id_produto': 32,
      'quantidade': 4,
      'comprado': true,
      'id_item_inventario': null,
      'produtos': {
        'nome': 'Ovos',
        'id_categoria': 1,
        'unidade_medida': 'unidade',
      },
    });
    expect(artigo.registadoNoInventario, false);
  });
}
