/// Modelos de estatísticas, sem dependências do Flutter ou do Supabase.
/// Quantidades de kg, litros e unidades nunca são somadas entre si.
class EstatisticasFamilia {
  const EstatisticasFamilia({
    required this.consumos,
    required this.desperdicios,
    required this.movimentosComPreco,
    required this.valorConsumido,
    required this.valorDesperdicado,
    required this.serie,
    required this.motivos,
    required this.produtos,
  });

  final int consumos;
  final int desperdicios;
  final int movimentosComPreco;
  final double valorConsumido;
  final double valorDesperdicado;
  final List<EstatisticaMensal> serie;
  final List<MotivoEstatistica> motivos;
  final List<ProdutoDesperdicado> produtos;

  int get totalMovimentos => consumos + desperdicios;
  int get movimentosSemPreco => totalMovimentos - movimentosComPreco;

  /// Cenário hipotético: reduzir uma percentagem das perdas com preço conhecido.
  /// Não representa uma poupança efetivamente realizada.
  double simulacaoPoupanca(double fracaoReducao) {
    final fracao = fracaoReducao.clamp(0.0, 1.0).toDouble();
    return valorDesperdicado * fracao;
  }

  factory EstatisticasFamilia.fromJson(Map<String, dynamic> json) {
    List<Map<String, dynamic>> linhas(String key) {
      final valor = json[key];
      if (valor is! List) return [];
      return valor.whereType<Map>().map(
        (linha) => Map<String, dynamic>.from(linha),
      ).toList();
    }

    return EstatisticasFamilia(
      consumos: _inteiro(json['consumos']),
      desperdicios: _inteiro(json['desperdicios']),
      movimentosComPreco: _inteiro(json['movimentos_com_preco']),
      valorConsumido: _decimal(json['valor_consumido']),
      valorDesperdicado: _decimal(json['valor_desperdicado']),
      serie: linhas('serie').map(EstatisticaMensal.fromJson).toList(),
      motivos: linhas('motivos').map(MotivoEstatistica.fromJson).toList(),
      produtos: linhas('produtos').map(ProdutoDesperdicado.fromJson).toList(),
    );
  }

  static int _inteiro(Object? valor) =>
      int.tryParse((valor ?? '0').toString()) ?? 0;

  static double _decimal(Object? valor) =>
      double.tryParse((valor ?? '0').toString()) ?? 0;

  static String euros(double valor) =>
      '${valor.toStringAsFixed(2).replaceAll('.', ',')} €';
}

class EstatisticaMensal {
  const EstatisticaMensal({
    required this.mes,
    required this.consumos,
    required this.desperdicios,
  });
  final String mes;
  final int consumos;
  final int desperdicios;

  factory EstatisticaMensal.fromJson(Map<String, dynamic> json) =>
      EstatisticaMensal(
        mes: (json['mes'] ?? '').toString(),
        consumos: int.tryParse((json['consumos'] ?? 0).toString()) ?? 0,
        desperdicios:
            int.tryParse((json['desperdicios'] ?? 0).toString()) ?? 0,
      );
}

class MotivoEstatistica {
  const MotivoEstatistica({
    required this.motivo,
    required this.ocorrencias,
  });
  final String motivo;
  final int ocorrencias;

  factory MotivoEstatistica.fromJson(Map<String, dynamic> json) =>
      MotivoEstatistica(
        motivo: (json['motivo'] ?? 'Sem motivo').toString(),
        ocorrencias: int.tryParse((json['ocorrencias'] ?? 0).toString()) ?? 0,
      );
}

class ProdutoDesperdicado {
  const ProdutoDesperdicado({
    required this.produto,
    required this.ocorrencias,
    required this.valorEstimado,
  });
  final String produto;
  final int ocorrencias;
  final double valorEstimado;

  factory ProdutoDesperdicado.fromJson(Map<String, dynamic> json) =>
      ProdutoDesperdicado(
        produto: (json['produto'] ?? 'Alimento').toString(),
        ocorrencias: int.tryParse((json['ocorrencias'] ?? 0).toString()) ?? 0,
        valorEstimado:
            double.tryParse((json['valor_estimado'] ?? 0).toString()) ?? 0,
      );
}
