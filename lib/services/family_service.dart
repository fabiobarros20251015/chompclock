import 'package:supabase_flutter/supabase_flutter.dart';

/// Família real no Supabase, distinta das famílias locais de demonstração.
class FamiliaRemota {
  final int id;
  final String nome;
  final String papel;
  final bool podeEditarInventario;
  final int totalMembros;

  const FamiliaRemota({
    required this.id,
    required this.nome,
    required this.papel,
    required this.podeEditarInventario,
    required this.totalMembros,
  });

  factory FamiliaRemota.fromJson(Map<String, dynamic> json) => FamiliaRemota(
        id: (json['id_familia'] as num).toInt(),
        nome: json['nome'] as String,
        papel: json['papel'] as String,
        podeEditarInventario: json['pode_editar_inventario'] as bool,
        totalMembros: (json['total_membros'] as num).toInt(),
      );
}

class MembroRemoto {
  final String nome;
  final String papel;
  final bool podeEditarInventario;

  const MembroRemoto({
    required this.nome,
    required this.papel,
    required this.podeEditarInventario,
  });

  factory MembroRemoto.fromJson(Map<String, dynamic> json) => MembroRemoto(
        nome: json['nome'] as String,
        papel: json['papel'] as String,
        podeEditarInventario: json['pode_editar_inventario'] as bool,
      );
}

/// Os RPCs aplicam as regras de autorização do lado do Supabase.
/// O cliente nunca decide quem é o criador ou que família pode consultar.
class FamilyService {
  final SupabaseClient _client;
  FamilyService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  Future<int> garantirPerfil() async {
    final result = await _client.rpc('cc_garantir_perfil');
    return (result as num).toInt();
  }

  Future<int> criarFamilia(String nome) async {
    final limpo = nome.trim();
    if (limpo.length < 2 || limpo.length > 120) {
      throw const FormatException('O nome deve ter entre 2 e 120 caracteres.');
    }
    final result = await _client.rpc('cc_criar_familia',
        params: {'p_nome': limpo});
    return (result as num).toInt();
  }

  Future<List<FamiliaRemota>> listarFamilias() async {
    final result = await _client.rpc('cc_minhas_familias');
    return _rows(result).map(FamiliaRemota.fromJson).toList(growable: false);
  }

  Future<List<MembroRemoto>> listarMembros(int idFamilia) async {
    final result = await _client.rpc('cc_membros_da_familia',
        params: {'p_id_familia': idFamilia});
    return _rows(result).map(MembroRemoto.fromJson).toList(growable: false);
  }

  static List<Map<String, dynamic>> _rows(dynamic result) =>
      (result as List<dynamic>).map((row) =>
          Map<String, dynamic>.from(row as Map)).toList(growable: false);
}
