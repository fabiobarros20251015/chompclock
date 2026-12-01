import 'package:supabase_flutter/supabase_flutter.dart';

/// Categoria partilhada do catálogo de alimentos (public.categorias).
class CategoriaRemota {
  final int id;
  final String nome;

  const CategoriaRemota({required this.id, required this.nome});

  factory CategoriaRemota.fromJson(Map<String, dynamic> json) => CategoriaRemota(
        id: (json['id_categoria'] as num).toInt(),
        nome: json['nome'] as String,
      );
}

/// Local de armazenamento pertencente a uma família.
class LocalRemoto {
  final int id;
  final String nome;

  const LocalRemoto({required this.id, required this.nome});

  factory LocalRemoto.fromJson(Map<String, dynamic> json) => LocalRemoto(
        id: (json['id_local'] as num).toInt(),
        nome: json['nome'] as String,
      );
}

/// Um lote é distinto de outros lotes do mesmo produto.
/// Quantidade, prazo e preço estão associados ao lote, não ao catálogo.
class ItemInventarioRemoto {
  final int id;
  final int familiaId;
  final String produto;
  final String categoria;
  final String unidade;
  final String local;
  final int localId;
  final double quantidade;
  final DateTime? validade;
  final double? precoTotal;
  final DateTime criadoEm;

  const ItemInventarioRemoto({
    required this.id,
    required this.familiaId,
    required this.produto,
    required this.categoria,
    required this.unidade,
    required this.local,
    required this.localId,
    required this.quantidade,
    required this.validade,
    required this.precoTotal,
    required this.criadoEm,
  });

  factory ItemInventarioRemoto.fromJson(Map<String, dynamic> json) {
    double? decimal(dynamic value) =>
        value == null ? null : double.parse(value.toString());

    final rawValidade = json['validade']?.toString();
    return ItemInventarioRemoto(
      id: (json['id_item'] as num).toInt(),
      familiaId: (json['id_familia'] as num).toInt(),
      produto: json['produto'] as String,
      categoria: json['categoria'] as String,
      unidade: json['unidade_medida'] as String,
      local: json['local'] as String,
      localId: (json['id_local'] as num).toInt(),
      quantidade: decimal(json['quantidade_atual'])!,
      validade: rawValidade == null ? null : DateTime.parse(rawValidade),
      precoTotal: decimal(json['preco_total']),
      criadoEm: DateTime.parse(json['criado_em'].toString()),
    );
  }

  bool get esgotado => quantidade <= 0;

  /// Dias até à validade usando datas locais sem considerar horas.
  /// Devolve null quando não existe prazo de validade.
  int? diasAteValidade({DateTime? hoje}) {
    final data = validade;
    if (data == null) return null;
    final agora = hoje ?? DateTime.now();
    final diaDeHoje = DateTime.utc(agora.year, agora.month, agora.day);
    final diaValidade = DateTime.utc(data.year, data.month, data.day);
    return diaValidade.difference(diaDeHoje).inDays;
  }
}

/// Motivo de desperdício definido no catálogo da base de dados.
class MotivoDesperdicioRemoto {
  final int id;
  final String descricao;

  const MotivoDesperdicioRemoto({required this.id, required this.descricao});

  factory MotivoDesperdicioRemoto.fromJson(Map<String, dynamic> json) =>
      MotivoDesperdicioRemoto(
        id: (json['id_motivo'] as num).toInt(),
        descricao: json['descricao'] as String,
      );
}

/// Movimento guardado em movimentos_inventario com autor e motivo.
class MovimentoInventarioRemoto {
  final int id;
  final int itemId;
  final String produto;
  final String unidade;
  final String tipo;
  final double quantidade;
  final DateTime registadoEm;
  final String utilizador;
  final String? motivo;

  const MovimentoInventarioRemoto({
    required this.id,
    required this.itemId,
    required this.produto,
    required this.unidade,
    required this.tipo,
    required this.quantidade,
    required this.registadoEm,
    required this.utilizador,
    required this.motivo,
  });

  factory MovimentoInventarioRemoto.fromJson(Map<String, dynamic> json) =>
      MovimentoInventarioRemoto(
        id: (json['id_movimento'] as num).toInt(),
        itemId: (json['id_item'] as num).toInt(),
        produto: json['produto'] as String,
        unidade: json['unidade_medida'] as String,
        tipo: json['tipo'] as String,
        quantidade: double.parse(json['quantidade'].toString()),
        registadoEm: DateTime.parse(json['registado_em'].toString()),
        utilizador: json['utilizador'] as String,
        motivo: json['motivo'] as String?,
      );
}

/// Lê e regista inventário real usando RPCs autorizados na base de dados.
/// Não utiliza SELECT/INSERT direto nem requer a chave service_role.
class InventoryService {
  final SupabaseClient _client;

  InventoryService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  Future<List<CategoriaRemota>> listarCategorias() async {
    final result = await _client.rpc('cc_listar_categorias');
    return _rows(result).map(CategoriaRemota.fromJson).toList(growable: false);
  }

  Future<List<LocalRemoto>> listarLocais(int familiaId) async {
    final result = await _client.rpc(
      'cc_listar_locais',
      params: {'p_id_familia': familiaId},
    );
    return _rows(result).map(LocalRemoto.fromJson).toList(growable: false);
  }

  Future<List<ItemInventarioRemoto>> listarInventario(int familiaId) async {
    final result = await _client.rpc(
      'cc_listar_inventario',
      params: {'p_id_familia': familiaId},
    );
    return _rows(result)
        .map(ItemInventarioRemoto.fromJson)
        .toList(growable: false);
  }

  Future<int> adicionarAlimento({
    required int familiaId,
    required String nomeProduto,
    required int categoriaId,
    required String unidade,
    required int localId,
    required double quantidade,
    DateTime? validade,
    double? precoTotal,
  }) async {
    final nome = nomeProduto.trim();
    if (nome.length < 2 || nome.length > 150) {
      throw const FormatException('Indica um nome entre 2 e 150 caracteres.');
    }
    if (!{'unidade', 'g', 'kg', 'ml', 'l'}.contains(unidade)) {
      throw const FormatException('Unidade de medida inválida.');
    }
    if (!quantidade.isFinite || quantidade <= 0 || quantidade >= 10000000) {
      throw const FormatException('A quantidade deve ser positiva.');
    }
    if (precoTotal != null &&
        (!precoTotal.isFinite || precoTotal < 0 || precoTotal >= 100000000)) {
      throw const FormatException('Introduz um preço válido.');
    }

    final dia = validade == null
        ? null
        : '${validade.year.toString().padLeft(4, '0')}-'
          '${validade.month.toString().padLeft(2, '0')}-'
          '${validade.day.toString().padLeft(2, '0')}';

    final result = await _client.rpc('cc_adicionar_alimento', params: {
      'p_id_familia': familiaId,
      'p_nome_produto': nome,
      'p_id_categoria': categoriaId,
      'p_unidade_medida': unidade,
      'p_id_local': localId,
      'p_quantidade': quantidade,
      'p_validade': dia,
      'p_preco_total': precoTotal,
    });
    return (result as num).toInt();
  }

  /// Obtém os motivos apresentados ao registar desperdício.
  Future<List<MotivoDesperdicioRemoto>> listarMotivosDesperdicio() async {
    final result = await _client.rpc('cc_listar_motivos_desperdicio');
    return _rows(result)
        .map(MotivoDesperdicioRemoto.fromJson)
        .toList(growable: false);
  }

  /// Devolve os últimos 100 movimentos da família ou de um lote.
  Future<List<MovimentoInventarioRemoto>> listarHistorico(
    int familiaId, {int? itemId}) async {
    final result = await _client.rpc('cc_listar_historico', params: {
      'p_id_familia': familiaId,
      'p_id_item': itemId,
    });
    return _rows(result)
        .map(MovimentoInventarioRemoto.fromJson)
        .toList(growable: false);
  }

  /// Consome parte ou todo o lote e regista o movimento numa transação SQL.
  Future<int> registarConsumo({
    required int familiaId,
    required int itemId,
    required double quantidade,
  }) async {
    _validarQuantidadeSaida(quantidade);
    final result = await _client.rpc('cc_registar_consumo', params: {
      'p_id_familia': familiaId,
      'p_id_item': itemId,
      'p_quantidade': quantidade,
    });
    return (result as num).toInt();
  }

  /// Regista perda de stock com motivo obrigatório e autoria auditável.
  Future<int> registarDesperdicio({
    required int familiaId,
    required int itemId,
    required double quantidade,
    required int motivoId,
  }) async {
    _validarQuantidadeSaida(quantidade);
    final result = await _client.rpc('cc_registar_desperdicio', params: {
      'p_id_familia': familiaId,
      'p_id_item': itemId,
      'p_quantidade': quantidade,
      'p_id_motivo': motivoId,
    });
    return (result as num).toInt();
  }

  /// Muda local, validade e preço original, sem alterar a quantidade.
  Future<int> atualizarDetalhesLote({
    required int familiaId,
    required int itemId,
    required int localId,
    DateTime? validade,
    double? precoTotal,
  }) async {
    if (precoTotal != null &&
        (!precoTotal.isFinite || precoTotal < 0 || precoTotal >= 100000000)) {
      throw const FormatException('Preço inválido.');
    }
    final result = await _client.rpc('cc_editar_detalhes_lote', params: {
      'p_id_familia': familiaId,
      'p_id_item': itemId,
      'p_id_local': localId,
      'p_validade': _dataISO(validade),
      'p_preco_total': precoTotal,
    });
    return (result as num).toInt();
  }

  static String? _dataISO(DateTime? data) => data == null
      ? null
      : '${data.year.toString().padLeft(4, '0')}-'
        '${data.month.toString().padLeft(2, '0')}-'
        '${data.day.toString().padLeft(2, '0')}';

  static void _validarQuantidadeSaida(double quantidade) {
    if (!quantidade.isFinite || quantidade <= 0 || quantidade >= 10000000) {
      throw const FormatException('Introduz uma quantidade positiva.');
    }
    if ((quantidade * 1000 - (quantidade * 1000).round()).abs() > 0.000001) {
      throw const FormatException('Utiliza no máximo 3 casas decimais.');
    }
  }

  static List<Map<String, dynamic>> _rows(dynamic result) {
    if (result is! List) {
      throw const FormatException('O servidor devolveu uma lista inválida.');
    }
    return result
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList(growable: false);
  }
}
