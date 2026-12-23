import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/dashboard_summary.dart';

/// Consulta os dados reais da família no Supabase, respeitando as políticas RLS.
/// Não contém credenciais nem modifica qualquer registo.
class DashboardFamiliaService {
  DashboardFamiliaService({SupabaseClient? cliente})
      : _cliente = cliente ?? Supabase.instance.client;

  final SupabaseClient _cliente;
  static const int _pagina = 300;

  Future<ResumoDashboard> carregarResumo({
    required int idFamilia,
    int diasAviso = 7,
  }) async {
    if (_cliente.auth.currentUser == null) {
      throw StateError('Inicia sessão para consultar o painel da família.');
    }
    if (idFamilia <= 0) {
      throw ArgumentError.value(idFamilia, 'idFamilia');
    }

    final rowsLotes = await _carregarLotes(idFamilia);
    final rowsListas = await _carregarListas(idFamilia);
    final idsListas = rowsListas
        .map((row) => (row['id_lista'] as num).toInt())
        .toList();
    final rowsCompras = await _carregarCompras(idsListas);

    final lotes = rowsLotes.map(_loteDaBase).toList();
    final porComprar = rowsCompras
        .where((row) => row['comprado'] != true)
        .length;

    return CalculadoraDashboard.calcular(
      lotes: lotes,
      artigosPorComprar: porComprar,
      agora: DateTime.now(),
      diasAviso: diasAviso,
    );
  }

  Future<List<Map<String, dynamic>>> _carregarLotes(int idFamilia) async {
    final resultado = <Map<String, dynamic>>[];
    var inicio = 0;
    while (true) {
      final pagina = await _cliente
          .from('itens_inventario')
          .select('''
            id_item, quantidade_atual, validade,
            produtos (nome, unidade_medida)
          ''')
          .eq('id_familia', idFamilia)
          .order('id_item', ascending: true)
          .range(inicio, inicio + _pagina - 1);
      resultado.addAll(pagina);
      if (pagina.length < _pagina) break;
      inicio += _pagina;
    }
    return resultado;
  }

  Future<List<Map<String, dynamic>>> _carregarListas(int idFamilia) async {
    final resultado = <Map<String, dynamic>>[];
    var inicio = 0;
    while (true) {
      final pagina = await _cliente
          .from('listas_compras')
          .select('id_lista')
          .eq('id_familia', idFamilia)
          .order('id_lista', ascending: true)
          .range(inicio, inicio + _pagina - 1);
      resultado.addAll(pagina);
      if (pagina.length < _pagina) break;
      inicio += _pagina;
    }
    return resultado;
  }

  Future<List<Map<String, dynamic>>> _carregarCompras(
    List<int> idsListas,
  ) async {
    if (idsListas.isEmpty) return [];

    final resultado = <Map<String, dynamic>>[];
    // Evita construir filtros IN demasiado compridos.
    for (var start = 0; start < idsListas.length; start += 40) {
      final end = (start + 40 < idsListas.length)
          ? start + 40
          : idsListas.length;
      final grupo = idsListas.sublist(start, end);
      var inicio = 0;
      while (true) {
        final pagina = await _cliente
            .from('itens_lista_compras')
            .select('id_item_lista, comprado')
            .inFilter('id_lista', grupo)
            .order('id_item_lista', ascending: true)
            .range(inicio, inicio + _pagina - 1);
        resultado.addAll(pagina);
        if (pagina.length < _pagina) break;
        inicio += _pagina;
      }
    }
    return resultado;
  }

  LoteDashboard _loteDaBase(Map<String, dynamic> row) {
    final produtoRaw = row['produtos'];
    final produto = produtoRaw is Map
        ? Map<String, dynamic>.from(produtoRaw)
        : <String, dynamic>{};

    final rawValidade = row['validade'];
    final validade = rawValidade == null
        ? null
        : DateTime.tryParse(rawValidade.toString());

    // PostgreSQL pode devolver DECIMAL como número ou como string.
    final quantidade = double.tryParse(
          (row['quantidade_atual'] ?? 0).toString(),
        ) ??
        0;

    return LoteDashboard(
      id: (row['id_item'] as num).toInt(),
      produto: (produto['nome'] ?? 'Alimento sem nome').toString(),
      quantidade: quantidade,
      unidade: (produto['unidade_medida'] ?? 'unid.').toString(),
      validade: validade,
    );
  }
}
