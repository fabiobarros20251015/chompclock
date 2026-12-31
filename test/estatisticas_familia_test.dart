import 'package:flutter_test/flutter_test.dart';
import 'package:chompclock/domain/estatisticas_familia.dart';

void main() {
  final json = <String, dynamic>{
    'consumos': '9',
    'desperdicios': 3,
    'movimentos_com_preco': 8,
    'valor_consumido': '12.30',
    'valor_desperdicado': 4.5,
    'serie': [
      {'mes': '2026-11', 'consumos': 4, 'desperdicios': '1'},
      {'mes': '2026-12', 'consumos': 5, 'desperdicios': 2},
    ],
    'motivos': [
      {'motivo': 'Validade ultrapassada', 'ocorrencias': '2'},
    ],
    'produtos': [
      {'produto': 'Leite', 'ocorrencias': '2', 'valor_estimado': '3.60'},
    ],
  };

  test('interpreta campos numéricos PostgreSQL recebidos como texto', () {
    final resumo = EstatisticasFamilia.fromJson(json);
    expect(resumo.consumos, 9);
    expect(resumo.desperdicios, 3);
    expect(resumo.movimentosComPreco, 8);
    expect(resumo.movimentosSemPreco, 4);
    expect(resumo.totalMovimentos, 12);
    expect(resumo.valorConsumido, 12.30);
    expect(resumo.valorDesperdicado, 4.5);
    expect(EstatisticasFamilia.euros(4.5), '4,50 €');
  });

  test('carrega série mensal e motivo do desperdício', () {
    final resumo = EstatisticasFamilia.fromJson(json);
    expect(resumo.serie.length, 2);
    expect(resumo.serie.first.mes, '2026-11');
    expect(resumo.serie.first.desperdicios, 1);
    expect(resumo.motivos.single.motivo, 'Validade ultrapassada');
    expect(resumo.produtos.single.produto, 'Leite');
    expect(resumo.produtos.single.valorEstimado, 3.60);
  });

  test('simulação calcula redução hipotética e limita percentagem', () {
    final resumo = EstatisticasFamilia.fromJson(json);
    expect(resumo.simulacaoPoupanca(.5), closeTo(2.25, 0.001));
    expect(resumo.simulacaoPoupanca(-1), 0);
    expect(resumo.simulacaoPoupanca(2), 4.5);
  });

  test('período sem movimentos devolve valores e listas vazias', () {
    final resumo = EstatisticasFamilia.fromJson(<String, dynamic>{
      'consumos': 0,
      'desperdicios': 0,
      'valor_consumido': 0,
      'valor_desperdicado': 0,
      'serie': [],
    });
    expect(resumo.totalMovimentos, 0);
    expect(resumo.movimentosSemPreco, 0);
    expect(resumo.produtos, isEmpty);
    expect(resumo.motivos, isEmpty);
    expect(resumo.simulacaoPoupanca(.5), 0);
  });
}
