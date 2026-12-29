import 'package:supabase_flutter/supabase_flutter.dart';

/// Resumo de custos da família baseado nos preços de lotes registados.
/// Os preços são opcionais, logo os valores são estimativas parciais.
class ResumoCustosFamilia {
  const ResumoCustosFamilia({
    required this.valorRegistado,
    required this.perdaEstimada,
    required this.lotesComPreco,
    required this.totalLotes,
  });

  final double valorRegistado;
  final double perdaEstimada;
  final int lotesComPreco;
  final int totalLotes;

  factory ResumoCustosFamilia.fromJson(Map<String, dynamic> json) {
    double decimal(String key) =>
        double.tryParse((json[key] ?? '0').toString()) ?? 0;
    int inteiro(String key) =>
        int.tryParse((json[key] ?? '0').toString()) ?? 0;

    return ResumoCustosFamilia(
      valorRegistado: decimal('valor_registado'),
      perdaEstimada: decimal('perda_estimada'),
      lotesComPreco: inteiro('lotes_com_preco'),
      totalLotes: inteiro('total_lotes'),
    );
  }

  /// Formatação simples em português sem dependências adicionais.
  static String euros(double valor) =>
      '${valor.toStringAsFixed(2).replaceAll('.', ',')} €';
}

class CustosFamiliaService {
  CustosFamiliaService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  /// A RPC verifica no servidor se a conta pertence à família.
  Future<ResumoCustosFamilia> carregar(int familiaId) async {
    if (familiaId <= 0) {
      throw const FormatException('Seleciona uma família válida.');
    }
    final resposta = await _client.rpc(
      'cc09_resumo_custos',
      params: {'p_id_familia': familiaId},
    );
    if (resposta is! List || resposta.isEmpty || resposta.first is! Map) {
      throw const FormatException('O servidor devolveu custos inválidos.');
    }
    return ResumoCustosFamilia.fromJson(
      Map<String, dynamic>.from(resposta.first as Map),
    );
  }
}
