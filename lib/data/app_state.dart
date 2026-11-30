import '../domain/models.dart';

/// Estado serializado exclusivamente para demonstração no dispositivo.
class AppState {
  static const version = 1;
  final List<Utilizador> utilizadores;
  final List<Familia> familias;
  final List<MembroFamilia> membros;
  final List<Convite> convites;
  final List<Categoria> categorias;
  final List<LocalArmazenamento> locais;
  final List<Produto> produtos;
  final List<ItemInventario> inventario;
  final List<MovimentoInventario> movimentos;
  final List<MotivoDesperdicio> motivos;
  final List<ListaCompras> listas;
  final List<ItemListaCompras> compras;
  final Set<String> alertasLidos;
  int? utilizadorAtualId;
  int diasAlerta;

  AppState({required this.utilizadores, required this.familias, required this.membros,
    required this.convites, required this.categorias, required this.locais,
    required this.produtos, required this.inventario, required this.movimentos,
    required this.motivos, required this.listas, required this.compras,
    required this.alertasLidos, this.utilizadorAtualId, this.diasAlerta = 3});

  Json toJson() => {
    'schema_version': version, 'utilizador_atual_id': utilizadorAtualId,
    'dias_alerta': diasAlerta, 'alertas_lidos': alertasLidos.toList(),
    'utilizadores': utilizadores.map((x) => x.toJson()).toList(),
    'familias': familias.map((x) => x.toJson()).toList(),
    'membros_familia': membros.map((x) => x.toJson()).toList(),
    'convites': convites.map((x) => x.toJson()).toList(),
    'categorias': categorias.map((x) => x.toJson()).toList(),
    'locais_armazenamento': locais.map((x) => x.toJson()).toList(),
    'produtos': produtos.map((x) => x.toJson()).toList(),
    'itens_inventario': inventario.map((x) => x.toJson()).toList(),
    'movimentos_inventario': movimentos.map((x) => x.toJson()).toList(),
    'motivos_desperdicio': motivos.map((x) => x.toJson()).toList(),
    'listas_compras': listas.map((x) => x.toJson()).toList(),
    'itens_lista_compras': compras.map((x) => x.toJson()).toList(),
  };

  factory AppState.fromJson(Json j) {
    if (j['schema_version'] != version) {
      throw const FormatException('Versão dos dados locais não suportada.');
    }
    List<T> read<T>(String key, T Function(Json) parse) =>
        (j[key] as List).map((x) => parse(Json.from(x as Map))).toList();
    final state = AppState(
      utilizadores: read('utilizadores', Utilizador.fromJson),
      familias: read('familias', Familia.fromJson),
      membros: read('membros_familia', MembroFamilia.fromJson),
      convites: read('convites', Convite.fromJson),
      categorias: read('categorias', Categoria.fromJson),
      locais: read('locais_armazenamento', LocalArmazenamento.fromJson),
      produtos: read('produtos', Produto.fromJson),
      inventario: read('itens_inventario', ItemInventario.fromJson),
      movimentos: read('movimentos_inventario', MovimentoInventario.fromJson),
      motivos: read('motivos_desperdicio', MotivoDesperdicio.fromJson),
      listas: read('listas_compras', ListaCompras.fromJson),
      compras: read('itens_lista_compras', ItemListaCompras.fromJson),
      alertasLidos: (j['alertas_lidos'] as List).cast<String>().toSet(),
      utilizadorAtualId: j['utilizador_atual_id'] as int?,
      diasAlerta: j['dias_alerta'] as int,
    );
    state.validate();
    return state;
  }

  AppState clone() => AppState.fromJson(toJson());

  void validate() {
    void require(bool condition) {
      if (!condition) throw const FormatException('Dados locais inconsistentes.');
    }
    Set<int> ids(Iterable<int> source) {
      final list = source.toList();
      final unique = list.toSet();
      require(unique.length == list.length && list.every((x) => x > 0));
      return unique;
    }
    final users = ids(utilizadores.map((x) => x.id));
    final houses = ids(familias.map((x) => x.id));
    final cats = ids(categorias.map((x) => x.id));
    final products = ids(produtos.map((x) => x.id));
    final slots = ids(locais.map((x) => x.id));
    final lots = ids(inventario.map((x) => x.id));
    final reasons = ids(motivos.map((x) => x.id));
    final lists = ids(listas.map((x) => x.id));
    ids(membros.map((x) => x.id)); ids(convites.map((x) => x.id));
    ids(movimentos.map((x) => x.id)); ids(compras.map((x) => x.id));
    require(utilizadorAtualId == null || users.contains(utilizadorAtualId));
    require([1, 3, 5, 7].contains(diasAlerta));
    for (final f in familias) { require(users.contains(f.criadoPor)); }
    for (final m in membros) {
      require(users.contains(m.utilizadorId) && houses.contains(m.familiaId));
    }
    for (final l in locais) { require(houses.contains(l.familiaId)); }
    for (final p in produtos) { require(cats.contains(p.categoriaId)); }
    for (final c in convites) {
      require(houses.contains(c.familiaId) && users.contains(c.convidadoPor));
    }
    for (final i in inventario) {
      require(houses.contains(i.familiaId) && products.contains(i.produtoId) &&
        users.contains(i.registadoPor) && slots.contains(i.localId));
      require(locais.firstWhere((l) => l.id == i.localId).familiaId == i.familiaId);
      require(i.quantidadeMilli >= 0 && i.quantidadeInicialMilli > 0 &&
        i.quantidadeMilli <= i.quantidadeInicialMilli);
      require(i.precoTotalCentimos == null || i.precoTotalCentimos! >= 0);
    }
    for (final m in movimentos) {
      require(lots.contains(m.itemId) && users.contains(m.utilizadorId) && m.quantidadeMilli > 0);
      require(m.tipo == TipoMovimento.desperdicio
        ? reasons.contains(m.motivoId) : m.motivoId == null);
    }
    for (final l in listas) { require(houses.contains(l.familiaId) && users.contains(l.criadoPor)); }
    for (final c in compras) {
      require(lists.contains(c.listaId) && products.contains(c.produtoId) && c.quantidadeMilli > 0);
    }
  }
}
