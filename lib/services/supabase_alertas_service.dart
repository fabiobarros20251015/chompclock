import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/alerta_validade.dart';

/// Comunica com as funções de alertas da versão 0.6.
/// A base de dados confirma sempre a identidade e a pertença à família.
class SupabaseAlertasService {
  SupabaseAlertasService({SupabaseClient? cliente})
      : _cliente = cliente ?? Supabase.instance.client;

  final SupabaseClient _cliente;

  Future<List<AlertaValidade>> listar({
    int? familiaId,
    int diasAntecedencia = 3,
  }) async {
    final resposta = await _cliente.rpc(
      'cc_v06_listar_alertas',
      params: {
        'p_familia_id': familiaId,
        'p_dias_antecedencia': diasAntecedencia,
      },
    );

    final linhas = resposta as List<dynamic>;
    return linhas
        .map((linha) => AlertaValidade.fromJson(
              Map<String, dynamic>.from(linha as Map),
            ))
        .toList();
  }

  Future<bool> marcarLido(int idAlerta) async {
    final resposta = await _cliente.rpc(
      'cc_v06_marcar_lido',
      params: {'p_id_alerta': idAlerta},
    );
    return resposta == true;
  }
}
