import 'package:flutter_test/flutter_test.dart';
import 'package:chompclock/domain/models.dart';
import 'package:chompclock/domain/validade_service.dart';

ItemInventario lote({int quantidade = 3000, DateTime? validade}) {
  return ItemInventario(
    id: 1, familiaId: 2, produtoId: 3, localId: 4, registadoPor: 5,
    quantidadeMilli: quantidade, quantidadeInicialMilli: 3000,
    validade: validade, precoTotalCentimos: 360,
    criadoEm: DateTime(2026, 12, 29),
  );
}

void main() {
  group('Regras de inventário', () {
    test('um consumo parcial diminui o stock sem alterar o lote original', () {
      final original = lote();
      final atualizado = original.retirar(500);
      expect(original.quantidadeMilli, 3000);
      expect(atualizado.quantidadeMilli, 2500);
      expect(atualizado.familiaId, 2);
    });

    test('não permite consumir zero, valor negativo ou mais que o stock', () {
      final original = lote();
      expect(() => original.retirar(0), throwsA(isA<DomainException>()));
      expect(() => original.retirar(-1), throwsA(isA<DomainException>()));
      expect(() => original.retirar(3001), throwsA(isA<DomainException>()));
    });

    test('repartição proporcional do custo regista 1,20 € de 3,60 €', () {
      expect(lote().custoEstimado(1000), 120);
      expect(lote().custoEstimado(500), 60);
    });

    test('alerta apenas lotes disponíveis e dentro do período', () {
      const service = ValidadeService();
      final agora = DateTime(2026, 12, 31, 23, 50);
      expect(service.diasAte(DateTime(2027, 1, 1), agora), 1);
      expect(service.deveAlertar(lote(validade: DateTime(2027, 1, 1)), agora, 3), isTrue);
      expect(service.deveAlertar(lote(validade: DateTime(2027, 1, 10)), agora, 3), isFalse);
      expect(service.deveAlertar(lote(quantidade: 0, validade: DateTime(2027, 1, 1)), agora, 3), isFalse);
      expect(service.deveAlertar(lote(), agora, 3), isFalse);
    });

    test('um membro inativo não pode alterar inventário', () {
      final membro = MembroFamilia(
        id: 1, familiaId: 2, utilizadorId: 3,
        permiteEdicao: true, ativo: false, aderiuEm: DateTime(2026, 12, 1),
      );
      expect(membro.podeEditar, isFalse);
      expect(membro.podeGerirMembros, isFalse);
    });

    test('só administrador ativo gere membros', () {
      final admin = MembroFamilia(
        id: 1, familiaId: 2, utilizadorId: 3,
        administrador: true, ativo: true, aderiuEm: DateTime(2026, 12, 1),
      );
      final membro = MembroFamilia(
        id: 2, familiaId: 2, utilizadorId: 4,
        permiteEdicao: true, aderiuEm: DateTime(2026, 12, 1),
      );
      expect(admin.podeGerirMembros, isTrue);
      expect(membro.podeGerirMembros, isFalse);
      expect(membro.podeEditar, isTrue);
    });
  });
}
