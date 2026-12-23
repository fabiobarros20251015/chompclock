import 'package:flutter_test/flutter_test.dart';
import 'package:chompclock/domain/dashboard_summary.dart';

void main() {
  final agora = DateTime(2026, 12, 23, 12);

  LoteDashboard lote(int id, int diasValidade, {double quantidade = 1}) =>
      LoteDashboard(
        id: id,
        produto: 'Alimento $id',
        quantidade: quantidade,
        unidade: 'unid.',
        validade: DateTime(2026, 12, 23).add(Duration(days: diasValidade)),
      );

  test('Distingue expirados de alimentos a expirar', () {
    final resumo = CalculadoraDashboard.calcular(
      lotes: [lote(1, -2), lote(2, 0), lote(3, 7), lote(4, 8)],
      artigosPorComprar: 3,
      agora: agora,
    );
    expect(resumo.totalLotesDisponiveis, 4);
    expect(resumo.lotesExpirados, 1);
    expect(resumo.lotesAPrazo, 2);
    expect(resumo.artigosPorComprar, 3);
  });

  test('Ignora lotes sem stock', () {
    final resumo = CalculadoraDashboard.calcular(
      lotes: [lote(1, -1, quantidade: 0), lote(2, 1)],
      artigosPorComprar: 0,
      agora: agora,
    );
    expect(resumo.totalLotesDisponiveis, 1);
    expect(resumo.lotesExpirados, 0);
    expect(resumo.lotesAPrazo, 1);
  });

  test('Ordena alimentos prioritários pela validade', () {
    final resumo = CalculadoraDashboard.calcular(
      lotes: [lote(1, 5), lote(2, -2), lote(3, 0)],
      artigosPorComprar: 0,
      agora: agora,
    );
    expect(resumo.lotesPrioritarios.map((e) => e.id), [2, 3, 1]);
  });

  test('Produtos sem validade não originam alertas', () {
    final resumo = CalculadoraDashboard.calcular(
      lotes: [
        const LoteDashboard(
          id: 1,
          produto: 'Arroz',
          quantidade: 2,
          unidade: 'kg',
        ),
      ],
      artigosPorComprar: 0,
      agora: agora,
    );
    expect(resumo.totalLotesDisponiveis, 1);
    expect(resumo.lotesPrioritarios, isEmpty);
  });
}
