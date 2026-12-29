import 'package:supabase_flutter/supabase_flutter.dart';

/// Lista de compras pertencente a uma família do Supabase.
class ListaComprasRemota {
  const ListaComprasRemota({
    required this.id,
    required this.familiaId,
    required this.titulo,
    required this.criadaEm,
  });

  final int id;
  final int familiaId;
  final String titulo;
  final DateTime criadaEm;

  factory ListaComprasRemota.fromJson(Map<String, dynamic> json) =>
      ListaComprasRemota(
        id: (json['id_lista'] as num).toInt(),
        familiaId: (json['id_familia'] as num).toInt(),
        titulo: json['titulo'] as String,
        criadaEm: DateTime.parse(json['criada_em'].toString()),
      );
}

/// Artigo da lista e dados do produto respetivo.
class ArtigoCompraRemoto {
  const ArtigoCompraRemoto({
    required this.id,
    required this.listaId,
    required this.produtoId,
    required this.nome,
    required this.categoriaId,
    required this.unidade,
    required this.quantidade,
    required this.comprado,
    this.idItemInventario,
  });

  final int id;
  final int listaId;
  final int produtoId;
  final String nome;
  final int categoriaId;
  final String unidade;
  final double quantidade;
  final bool comprado;
  final int? idItemInventario;

  bool get registadoNoInventario => idItemInventario != null;

  factory ArtigoCompraRemoto.fromJson(Map<String, dynamic> json) {
    final produto = Map<String, dynamic>.from(json['produtos'] as Map);
    return ArtigoCompraRemoto(
      id: (json['id_item_lista'] as num).toInt(),
      listaId: (json['id_lista'] as num).toInt(),
      produtoId: (json['id_produto'] as num).toInt(),
      nome: produto['nome'] as String,
      categoriaId: (produto['id_categoria'] as num).toInt(),
      unidade: produto['unidade_medida'] as String,
      quantidade: double.parse(json['quantidade'].toString()),
      comprado: json['comprado'] as bool,
      idItemInventario: json['id_item_inventario'] == null
          ? null : (json['id_item_inventario'] as num).toInt(),
    );
  }
}

/// Regras de validação utilizadas pelos formulários de compras.
abstract final class ComprasValidacao {
  static const unidades = <String>['unidade', 'g', 'kg', 'ml', 'l'];

  static String validarTitulo(String texto) {
    final valor = texto.trim();
    if (valor.length < 2 || valor.length > 120) {
      throw const FormatException('O título deve ter entre 2 e 120 caracteres.');
    }
    return valor;
  }

  static String validarNome(String texto) {
    final valor = texto.trim();
    if (valor.length < 2 || valor.length > 150) {
      throw const FormatException('O nome deve ter entre 2 e 150 caracteres.');
    }
    return valor;
  }

  static double quantidade(String texto) {
    final limpo = texto.trim().replaceAll(',', '.');
    if (!RegExp(r'^\d+(?:\.\d{1,3})?$').hasMatch(limpo)) {
      throw const FormatException('Indica uma quantidade com até 3 casas decimais.');
    }
    final valor = double.tryParse(limpo);
    if (valor == null || !valor.isFinite || valor <= 0 || valor >= 10000000) {
      throw const FormatException('A quantidade deve ser positiva.');
    }
    return valor;
  }
}

/// As permissões de leitura e edição são verificadas pelas políticas RLS.
/// Nunca envia uma chave privilegiada para o telemóvel.
class ShoppingService {
  ShoppingService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<List<ListaComprasRemota>> listarListas(int familiaId) async {
    final resultado = await _client
        .from('listas_compras')
        .select('id_lista,id_familia,titulo,criada_em')
        .eq('id_familia', familiaId)
        .order('criada_em', ascending: false);
    return (resultado as List<dynamic>)
        .map((linha) => ListaComprasRemota.fromJson(
              Map<String, dynamic>.from(linha as Map)))
        .toList(growable: false);
  }

  Future<int> criarLista({
    required int familiaId,
    required int utilizadorId,
    required String titulo,
  }) async {
    final nome = ComprasValidacao.validarTitulo(titulo);
    final resultado = await _client
        .from('listas_compras')
        .insert({
          'id_familia': familiaId,
          'criado_por': utilizadorId,
          'titulo': nome,
        })
        .select('id_lista')
        .single();
    return (resultado['id_lista'] as num).toInt();
  }

  Future<List<ArtigoCompraRemoto>> listarArtigos(int listaId) async {
    final resultado = await _client
        .from('itens_lista_compras')
        .select('id_item_lista,id_lista,id_produto,quantidade,comprado,id_item_inventario,'
            'produtos(nome,unidade_medida,id_categoria)')
        .eq('id_lista', listaId)
        .order('comprado')
        .order('id_item_lista');
    return (resultado as List<dynamic>)
        .map((linha) => ArtigoCompraRemoto.fromJson(
              Map<String, dynamic>.from(linha as Map)))
        .toList(growable: false);
  }

  Future<int> adicionarArtigo({
    required int listaId,
    required String nomeProduto,
    required int categoriaId,
    required String unidade,
    required String quantidadeTexto,
  }) async {
    final nome = ComprasValidacao.validarNome(nomeProduto);
    final quantidade = ComprasValidacao.quantidade(quantidadeTexto);
    if (!ComprasValidacao.unidades.contains(unidade)) {
      throw const FormatException('Unidade de medida inválida.');
    }

    // O catálogo é partilhado e utiliza as categorias do DER existente.
    // Se o produto já estiver registado, não cria outra entrada igual.
    final existentes = await _client
        .from('produtos')
        .select('id_produto')
        .eq('nome', nome)
        .eq('id_categoria', categoriaId)
        .eq('unidade_medida', unidade)
        .limit(1);

    int produtoId;
    if (existentes.isNotEmpty) {
      produtoId = (existentes.first['id_produto'] as num).toInt();
    } else {
      final produto = await _client
          .from('produtos')
          .insert({
            'nome': nome,
            'id_categoria': categoriaId,
            'unidade_medida': unidade,
          })
          .select('id_produto')
          .single();
      produtoId = (produto['id_produto'] as num).toInt();
    }

    final criado = await _client
        .from('itens_lista_compras')
        .insert({
          'id_lista': listaId,
          'id_produto': produtoId,
          'quantidade': quantidade,
          'comprado': false,
        })
        .select('id_item_lista')
        .single();
    return (criado['id_item_lista'] as num).toInt();
  }

  /// Converte um artigo comprado num lote uma única vez.
  /// O servidor bloqueia o artigo e cria o lote + movimento na mesma transação.
  /// Se a operação for repetida, devolve o ID do mesmo lote (não duplica).
  Future<int> registarCompraNoInventario({
    required int artigoId,
    required int localId,
    DateTime? validade,
    double? precoTotal,
  }) async {
    if (artigoId <= 0 || localId <= 0) {
      throw const FormatException('Seleciona um artigo e um local válidos.');
    }
    if (precoTotal != null &&
        (!precoTotal.isFinite || precoTotal < 0 || precoTotal >= 100000000)) {
      throw const FormatException('Introduz um preço válido.');
    }
    final dia = validade == null ? null
        : '${validade.year.toString().padLeft(4, '0')}-'
          '${validade.month.toString().padLeft(2, '0')}-'
          '${validade.day.toString().padLeft(2, '0')}';
    final result = await _client.rpc(
      'cc09_registar_compra_no_inventario',
      params: {
        'p_id_artigo': artigoId,
        'p_id_local': localId,
        'p_validade': dia,
        'p_preco_total': precoTotal,
      },
    );
    return (result as num).toInt();
  }

  Future<void> definirComprado(int artigoId, bool comprado) async {
    final alterado = await _client
        .from('itens_lista_compras')
        .update({'comprado': comprado})
        .eq('id_item_lista', artigoId)
        .select('id_item_lista');
    if (alterado.isEmpty) {
      throw StateError('Não tens permissão para alterar este artigo.');
    }
  }

  Future<void> removerArtigo(int artigoId) async {
    final removido = await _client
        .from('itens_lista_compras')
        .delete()
        .eq('id_item_lista', artigoId)
        .select('id_item_lista');
    if (removido.isEmpty) {
      throw StateError('Não tens permissão para remover este artigo.');
    }
  }
}
