import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/convites_validacao.dart';

class ConviteFamiliar {
  const ConviteFamiliar({
    required this.id,
    required this.email,
    required this.codigo,
    required this.estado,
    required this.expiraEm,
    required this.podeEditar,
  });

  final int id;
  final String email;
  final String codigo;
  final String estado;
  final DateTime expiraEm;
  final bool podeEditar;

  bool get pendente => estado == 'pendente';

  factory ConviteFamiliar.fromJson(Map<String, dynamic> json) {
    return ConviteFamiliar(
      id: (json['id_convite'] as num).toInt(),
      email: json['email_destino'].toString(),
      codigo: json['codigo'].toString(),
      estado: json['estado'].toString(),
      expiraEm: DateTime.parse(json['expira_em'].toString()),
      podeEditar: json['pode_editar_inventario'] == true,
    );
  }
}

class PermissaoFamiliar {
  const PermissaoFamiliar({
    required this.id,
    required this.nome,
    required this.email,
    required this.papel,
    required this.estado,
    required this.podeEditar,
  });

  final int id;
  final String nome;
  final String email;
  final String papel;
  final String estado;
  final bool podeEditar;

  bool get administrador => papel == 'administrador';
  bool get ativo => estado == 'ativo';

  factory PermissaoFamiliar.fromJson(Map<String, dynamic> json) {
    return PermissaoFamiliar(
      id: (json['id_membro'] as num).toInt(),
      nome: json['nome'].toString(),
      email: json['email'].toString(),
      papel: json['papel'].toString(),
      estado: json['estado'].toString(),
      podeEditar: json['pode_editar_inventario'] == true,
    );
  }
}

/// Todas as operações são feitas por RPCs que verificam no Supabase
/// a identidade, o email e o papel do membro na família.
class FamilyInvitesService {
  FamilyInvitesService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  static List<Map<String, dynamic>> _rows(dynamic resposta) {
    return (resposta as List<dynamic>)
        .map((r) => Map<String, dynamic>.from(r as Map))
        .toList(growable: false);
  }

  Future<String> criarConvite({
    required int familiaId,
    required String email,
    required bool podeEditar,
  }) async {
    if (familiaId <= 0) {
      throw const FormatException('Seleciona uma família válida.');
    }
    final resposta = await _client.rpc('cc10_criar_convite', params: {
      'p_id_familia': familiaId,
      'p_email_destino': ConvitesValidacao.email(email),
      'p_pode_editar_inventario': podeEditar,
    });
    return ConvitesValidacao.codigo(resposta.toString());
  }

  Future<int> aceitarConvite(String codigo) async {
    final resposta = await _client.rpc('cc10_aceitar_convite', params: {
      'p_codigo': ConvitesValidacao.codigo(codigo),
    });
    return (resposta as num).toInt();
  }

  Future<List<ConviteFamiliar>> listarConvites(int familiaId) async {
    final resposta = await _client.rpc('cc10_listar_convites', params: {
      'p_id_familia': familiaId,
    });
    return _rows(resposta).map(ConviteFamiliar.fromJson).toList(growable: false);
  }

  Future<List<PermissaoFamiliar>> listarPermissoes(int familiaId) async {
    final resposta = await _client.rpc('cc10_listar_permissoes', params: {
      'p_id_familia': familiaId,
    });
    return _rows(resposta)
        .map(PermissaoFamiliar.fromJson)
        .toList(growable: false);
  }

  Future<void> definirPermissao({
    required int familiaId,
    required int membroId,
    required bool podeEditar,
  }) async {
    await _client.rpc('cc10_definir_permissao', params: {
      'p_id_familia': familiaId,
      'p_id_membro': membroId,
      'p_pode_editar_inventario': podeEditar,
    });
  }
}
