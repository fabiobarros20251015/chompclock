/// Representa um aviso de validade de um lote real guardado no Supabase.
class AlertaValidade {
  const AlertaValidade({
    required this.idAlerta,
    required this.idFamilia,
    required this.nomeFamilia,
    required this.idItem,
    required this.nomeProduto,
    required this.nomeLocal,
    required this.quantidadeAtual,
    required this.unidadeMedida,
    required this.validade,
    required this.diasRestantes,
    required this.estado,
  });

  final int idAlerta;
  final int idFamilia;
  final String nomeFamilia;
  final int idItem;
  final String nomeProduto;
  final String nomeLocal;
  final double quantidadeAtual;
  final String unidadeMedida;
  final DateTime validade;
  final int diasRestantes;
  final String estado;

  bool get estaLido => estado.toLowerCase() == 'lido';
  bool get estaExpirado => diasRestantes < 0;
  bool get expiraHoje => diasRestantes == 0;

  String get situacao {
    if (estaExpirado) {
      final dias = -diasRestantes;
      return dias == 1 ? 'Expirou há 1 dia' : 'Expirou há $dias dias';
    }
    if (expiraHoje) return 'Expira hoje';
    if (diasRestantes == 1) return 'Expira amanhã';
    return 'Expira em $diasRestantes dias';
  }

  String get quantidadeFormatada {
    final quantidadeTexto = quantidadeAtual == quantidadeAtual.roundToDouble()
        ? quantidadeAtual.toStringAsFixed(0)
        : quantidadeAtual.toStringAsFixed(3).replaceFirst(RegExp(r'0+$'), '')
            .replaceFirst(RegExp(r'\.$'), '');
    return '$quantidadeTexto $unidadeMedida';
  }

  String get validadeFormatada {
    final dia = validade.day.toString().padLeft(2, '0');
    final mes = validade.month.toString().padLeft(2, '0');
    return '$dia/$mes/${validade.year}';
  }

  AlertaValidade copiarCom({String? estado}) => AlertaValidade(
        idAlerta: idAlerta,
        idFamilia: idFamilia,
        nomeFamilia: nomeFamilia,
        idItem: idItem,
        nomeProduto: nomeProduto,
        nomeLocal: nomeLocal,
        quantidadeAtual: quantidadeAtual,
        unidadeMedida: unidadeMedida,
        validade: validade,
        diasRestantes: diasRestantes,
        estado: estado ?? this.estado,
      );

  factory AlertaValidade.fromJson(Map<String, dynamic> json) {
    int inteiro(Object? valor) =>
        valor is int ? valor : int.parse(valor.toString());

    double decimal(Object? valor) =>
        valor is num ? valor.toDouble() : double.parse(valor.toString());

    return AlertaValidade(
      idAlerta: inteiro(json['id_alerta']),
      idFamilia: inteiro(json['id_familia']),
      nomeFamilia: json['nome_familia']?.toString() ?? '',
      idItem: inteiro(json['id_item']),
      nomeProduto: json['nome_produto']?.toString() ?? '',
      nomeLocal: json['nome_local']?.toString() ?? '',
      quantidadeAtual: decimal(json['quantidade_atual']),
      unidadeMedida: json['unidade_medida']?.toString() ?? '',
      validade: DateTime.parse(json['validade'].toString()),
      diasRestantes: inteiro(json['dias_restantes']),
      estado: json['estado']?.toString() ?? 'pendente',
    );
  }
}
