import 'package:flutter_test/flutter_test.dart';
import 'package:chompclock/domain/dashboard_summary.dart';

void main() {
  group('Painel familiar', () {
    final agora = DateTime(2026, 12, 31, 12, 30);

    test('separa expirados, próximos de expirar e produtos sem stock', () {
      final lotes = <LoteDashboard>[
        LoteDashboard(id: 1, produto: 'Iogurte', quantidade: 4, unidade: 'unidade',
          validade: DateTime(2026, 12, 30)),
        LoteDashboard(id: 2, produto: 'Leite', quantidade: 2, unidade: 'unidade',
          validade: DateTime(2026, 12, 31)),
        LoteDashboard(id: 3, produto: 'Arroz', quantidade: 1, unidade: 'kg',
          validade: DateTime(2027, 1, 7)),
        LoteDashboard(id: 4, produto: 'Pão', quantidade: 1, unidade: 'unidade',
          validade: DateTime(2027, 1, 8)),
        const LoteDashboard(id: 5, produto: 'Azeite', quantidade: 1, unidade: 'l'),
        LoteDashboard(id: 6, produto: 'Banana', quantidade: 0, unidade: 'unidade',
          validade: DateTime(2026, 12, 28)),
      ];
      final r = CalculadoraDashboard.calcular(
        lotes: lotes, artigosPorComprar: 3, agora: agora,
      );
      expect(r.totalLotesDisponiveis, 5);
      expect(r.lotesExpirados, 1);
      expect(r.lotesAPrazo, 2);
      expect(r.artigosPorComprar, 3);
      expect(r.lotesPrioritarios.map((e) => e.id).toList(), [1, 2, 3]);
      expect(r.atualizadoEm, agora);
    });

    test('funciona quando o inventário está vazio', () {
      final r = CalculadoraDashboard.calcular(
        lotes: const [], artigosPorComprar: 0, agora: agora,
      );
      expect(r.totalLotesDisponiveis, 0);
      expect(r.lotesExpirados, 0);
      expect(r.lotesAPrazo, 0);
      expect(r.lotesPrioritarios, isEmpty);
    });

    test('não aceita parâmetros negativos', () {
      expect(() => CalculadoraDashboard.calcular(
        lotes: const [], artigosPorComprar: -1, agora: agora,
      ), throwsArgumentError);
      expect(() => CalculadoraDashboard.calcular(
        lotes: const [], artigosPorComprar: 0, agora: agora, diasAviso: -1,
      ), throwsArgumentError);
    });
  });
}
