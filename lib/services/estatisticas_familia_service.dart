import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/estatisticas_familia.dart';

/// Consultas de estatísticas da família. A RPC valida a pertença à família.
class EstatisticasFamiliaService {
  EstatisticasFamiliaService({SupabaseClient? cliente})
      : _cliente = cliente ?? Supabase.instance.client;

  final SupabaseClient _cliente;

  Future<EstatisticasFamilia> carregar({
    required int idFamilia,
    int ultimosDias = 90,
    DateTime? agora,
  }) async {
    if (_cliente.auth.currentUser == null) {
      throw StateError('Inicia sessão para consultar as estatísticas.');
    }
    if (idFamilia <= 0) {
      throw ArgumentError.value(idFamilia, 'idFamilia');
    }
    if (ultimosDias < 1 || ultimosDias > 365) {
      throw ArgumentError.value(ultimosDias, 'ultimosDias');
    }

    final hoje = agora ?? DateTime.now();
    final fim = DateTime.utc(hoje.year, hoje.month, hoje.day);
    final inicio = fim.subtract(Duration(days: ultimosDias - 1));
    String dataSql(DateTime data) => data.toIso8601String().substring(0, 10);

    final resposta = await _cliente.rpc(
      'cc11_estatisticas_familia',
      params: {
        'p_id_familia': idFamilia,
        'p_data_inicio': dataSql(inicio),
        'p_data_fim': dataSql(fim),
      },
    );

    if (resposta is Map) {
      return EstatisticasFamilia.fromJson(
        Map<String, dynamic>.from(resposta),
      );
    }
    throw const FormatException('O Supabase devolveu estatísticas inválidas.');
  }
}
