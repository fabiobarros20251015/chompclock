import 'package:flutter_test/flutter_test.dart';
import 'package:chompclock/domain/alerta_validade.dart';

AlertaValidade alerta(int dias, {String estado = 'pendente', double quantidade = 1.5}) {
  return AlertaValidade(
    idAlerta: 11, idFamilia: 2, nomeFamilia: 'Família Teste', idItem: 4,
    nomeProduto: 'Leite', nomeLocal: 'Frigorífico',
    quantidadeAtual: quantidade, unidadeMedida: 'l',
    validade: DateTime(2027, 1, 2), diasRestantes: dias, estado: estado,
  );
}

void main() {
  group('Alertas de validade', () {
    test('distingue expirado, hoje, amanhã e dias futuros', () {
      expect(alerta(-1).situacao, 'Expirou há 1 dia');
      expect(alerta(-3).situacao, 'Expirou há 3 dias');
      expect(alerta(0).situacao, 'Expira hoje');
      expect(alerta(1).situacao, 'Expira amanhã');
      expect(alerta(7).situacao, 'Expira em 7 dias');
    });

    test('formata quantidade e data', () {
      expect(alerta(1).quantidadeFormatada, '1.5 l');
      expect(alerta(1, quantidade: 2).quantidadeFormatada, '2 l');
      expect(alerta(1).validadeFormatada, '02/01/2027');
    });

    test('ao marcar como lido preserva os restantes dados', () {
      final original = alerta(3);
      final lido = original.copiarCom(estado: 'lido');
      expect(original.estaLido, isFalse);
      expect(lido.estaLido, isTrue);
      expect(lido.idFamilia, original.idFamilia);
      expect(lido.idItem, original.idItem);
    });

    test('interpreta números da base de dados devolvidos como texto', () {
      final r = AlertaValidade.fromJson({
        'id_alerta': '8', 'id_familia': 3, 'nome_familia': 'Família A',
        'id_item': '5', 'nome_produto': 'Arroz', 'nome_local': 'Despensa',
        'quantidade_atual': '1.250', 'unidade_medida': 'kg',
        'validade': '2027-01-03', 'dias_restantes': '3', 'estado': 'lido',
      });
      expect(r.estaLido, isTrue);
      expect(r.quantidadeFormatada, '1.25 kg');
      expect(r.diasRestantes, 3);
    });
  });
}
