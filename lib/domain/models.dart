typedef Json = Map<String, dynamic>;

DateTime? parseOptionalDate(dynamic value) =>
    value == null ? null : DateTime.parse(value as String);

class DomainException implements Exception {
  final String message;
  const DomainException(this.message);
  @override
  String toString() => message;
}

enum UnidadeMedida {
  unidade('unidade', 'un.'), g('g', 'g'), kg('kg', 'kg'), ml('ml', 'ml'), l('l', 'L');
  const UnidadeMedida(this.sql, this.label);
  final String sql;
  final String label;
}

enum TipoMovimento {
  entrada('Entrada'), consumo('Consumo'), desperdicio('Desperdício');
  const TipoMovimento(this.label);
  final String label;
}

/// Perfil local. A palavra-passe e o seu hash NÃO entram no cliente.
/// Autenticação real deve ser responsabilidade da futura API.
class Utilizador {
  final int id;
  final String nome;
  final String email;
  final DateTime criadoEm;
  const Utilizador({required this.id, required this.nome, required this.email,
    required this.criadoEm});
  Json toJson() => {'id_utilizador': id, 'nome': nome, 'email': email,
    'criado_em': criadoEm.toIso8601String()};
  factory Utilizador.fromJson(Json j) => Utilizador(id: j['id_utilizador'] as int,
    nome: j['nome'] as String, email: j['email'] as String,
    criadoEm: DateTime.parse(j['criado_em'] as String));
}

class Familia {
  final int id;
  final String nome;
  final int criadoPor;
  final DateTime criadoEm;
  const Familia({required this.id, required this.nome, required this.criadoPor,
    required this.criadoEm});
  Json toJson() => {'id_familia': id, 'nome': nome, 'criado_por': criadoPor,
    'criado_em': criadoEm.toIso8601String()};
  factory Familia.fromJson(Json j) => Familia(id: j['id_familia'] as int,
    nome: j['nome'] as String, criadoPor: j['criado_por'] as int,
    criadoEm: DateTime.parse(j['criado_em'] as String));
}

class MembroFamilia {
  final int id;
  final int familiaId;
  final int utilizadorId;
  final bool administrador;
  final bool ativo;
  final bool permiteEdicao;
  final DateTime aderiuEm;
  const MembroFamilia({required this.id, required this.familiaId,
    required this.utilizadorId, this.administrador = false, this.ativo = true,
    this.permiteEdicao = false, required this.aderiuEm});
  bool get podeEditar => ativo && (administrador || permiteEdicao);
  bool get podeGerirMembros => ativo && administrador;
  MembroFamilia withPermission(bool value) => MembroFamilia(id: id,
    familiaId: familiaId, utilizadorId: utilizadorId, administrador: administrador,
    ativo: ativo, permiteEdicao: value, aderiuEm: aderiuEm);
  Json toJson() => {'id_membro': id, 'id_familia': familiaId,
    'id_utilizador': utilizadorId, 'papel': administrador ? 'administrador' : 'membro',
    'estado': ativo ? 'ativo' : 'inativo', 'pode_editar_inventario': permiteEdicao,
    'aderiu_em': aderiuEm.toIso8601String()};
  factory MembroFamilia.fromJson(Json j) => MembroFamilia(id: j['id_membro'] as int,
    familiaId: j['id_familia'] as int, utilizadorId: j['id_utilizador'] as int,
    administrador: j['papel'] == 'administrador', ativo: j['estado'] == 'ativo',
    permiteEdicao: j['pode_editar_inventario'] as bool? ?? false,
    aderiuEm: DateTime.parse(j['aderiu_em'] as String));
}

class Convite {
  final int id;
  final int familiaId;
  final int convidadoPor;
  final String emailDestino;
  final String codigo;
  final String estado;
  final bool permiteEdicao;
  final DateTime expiraEm;
  const Convite({required this.id, required this.familiaId, required this.convidadoPor,
    required this.emailDestino, required this.codigo, this.estado = 'pendente',
    required this.permiteEdicao, required this.expiraEm});
  bool disponivel(DateTime now) => estado == 'pendente' && now.isBefore(expiraEm);
  Convite aceitar() => Convite(id: id, familiaId: familiaId,
    convidadoPor: convidadoPor, emailDestino: emailDestino, codigo: codigo,
    estado: 'aceite', permiteEdicao: permiteEdicao, expiraEm: expiraEm);
  Json toJson() => {'id_convite': id, 'id_familia': familiaId,
    'convidado_por': convidadoPor, 'email_destino': emailDestino, 'codigo': codigo,
    'estado': estado, 'pode_editar_inventario': permiteEdicao,
    'expira_em': expiraEm.toIso8601String()};
  factory Convite.fromJson(Json j) => Convite(id: j['id_convite'] as int,
    familiaId: j['id_familia'] as int, convidadoPor: j['convidado_por'] as int,
    emailDestino: j['email_destino'] as String, codigo: j['codigo'] as String,
    estado: j['estado'] as String, permiteEdicao: j['pode_editar_inventario'] as bool,
    expiraEm: DateTime.parse(j['expira_em'] as String));
}

class Categoria {
  final int id;
  final String nome;
  const Categoria(this.id, this.nome);
  Json toJson() => {'id_categoria': id, 'nome': nome};
  factory Categoria.fromJson(Json j) => Categoria(j['id_categoria'] as int, j['nome'] as String);
}

class LocalArmazenamento {
  final int id;
  final int familiaId;
  final String nome;
  const LocalArmazenamento(this.id, this.familiaId, this.nome);
  Json toJson() => {'id_local': id, 'id_familia': familiaId, 'nome': nome};
  factory LocalArmazenamento.fromJson(Json j) => LocalArmazenamento(
    j['id_local'] as int, j['id_familia'] as int, j['nome'] as String);
}

class Produto {
  final int id;
  final int categoriaId;
  final String nome;
  final UnidadeMedida unidade;
  const Produto({required this.id, required this.categoriaId,
    required this.nome, required this.unidade});
  Json toJson() => {'id_produto': id, 'id_categoria': categoriaId,
    'nome': nome, 'unidade_medida': unidade.sql};
  factory Produto.fromJson(Json j) => Produto(id: j['id_produto'] as int,
    categoriaId: j['id_categoria'] as int, nome: j['nome'] as String,
    unidade: UnidadeMedida.values.firstWhere((u) => u.sql == j['unidade_medida']));
}

/// Cada registo representa um lote. Quantidades com precisão de 0,001.
class ItemInventario {
  final int id;
  final int familiaId;
  final int produtoId;
  final int localId;
  final int registadoPor;
  final int quantidadeMilli;
  final int quantidadeInicialMilli;
  final DateTime? validade;
  final int? precoTotalCentimos;
  final DateTime criadoEm;
  const ItemInventario({required this.id, required this.familiaId,
    required this.produtoId, required this.localId, required this.registadoPor,
    required this.quantidadeMilli, required this.quantidadeInicialMilli,
    required this.validade, required this.precoTotalCentimos, required this.criadoEm});

  ItemInventario retirar(int quantidade) {
    if (quantidade <= 0) throw const DomainException('Indica uma quantidade superior a zero.');
    if (quantidade > quantidadeMilli) {
      throw const DomainException('A quantidade é superior ao stock disponível.');
    }
    return ItemInventario(id: id, familiaId: familiaId, produtoId: produtoId,
      localId: localId, registadoPor: registadoPor,
      quantidadeMilli: quantidadeMilli - quantidade,
      quantidadeInicialMilli: quantidadeInicialMilli, validade: validade,
      precoTotalCentimos: precoTotalCentimos, criadoEm: criadoEm);
  }

  ItemInventario atualizarDados({required int local, required DateTime? data,
    required int? preco}) => ItemInventario(id: id, familiaId: familiaId,
    produtoId: produtoId, localId: local, registadoPor: registadoPor,
    quantidadeMilli: quantidadeMilli, quantidadeInicialMilli: quantidadeInicialMilli,
    validade: data, precoTotalCentimos: preco, criadoEm: criadoEm);

  int? custoEstimado(int quantidade) {
    if (precoTotalCentimos == null) return null;
    final denominator = BigInt.from(quantidadeInicialMilli);
    final numerator = BigInt.from(precoTotalCentimos!) * BigInt.from(quantidade);
    // Arredondamento a cêntimos sem overflow nem operações de ponto flutuante.
    return ((numerator + denominator ~/ BigInt.from(2)) ~/ denominator).toInt();
  }
  Json toJson() => {'id_item': id, 'id_familia': familiaId, 'id_produto': produtoId,
    'id_local': localId, 'registado_por': registadoPor,
    'quantidade_milli': quantidadeMilli, 'quantidade_inicial_milli': quantidadeInicialMilli,
    'validade': validade?.toIso8601String(), 'preco_total_centimos': precoTotalCentimos,
    'criado_em': criadoEm.toIso8601String()};
  factory ItemInventario.fromJson(Json j) => ItemInventario(id: j['id_item'] as int,
    familiaId: j['id_familia'] as int, produtoId: j['id_produto'] as int,
    localId: j['id_local'] as int, registadoPor: j['registado_por'] as int,
    quantidadeMilli: j['quantidade_milli'] as int,
    quantidadeInicialMilli: j['quantidade_inicial_milli'] as int,
    validade: parseOptionalDate(j['validade']),
    precoTotalCentimos: j['preco_total_centimos'] as int?,
    criadoEm: DateTime.parse(j['criado_em'] as String));
}

class MotivoDesperdicio {
  final int id;
  final String descricao;
  const MotivoDesperdicio(this.id, this.descricao);
  Json toJson() => {'id_motivo': id, 'descricao': descricao};
  factory MotivoDesperdicio.fromJson(Json j) => MotivoDesperdicio(
    j['id_motivo'] as int, j['descricao'] as String);
}

class MovimentoInventario {
  final int id;
  final int itemId;
  final int utilizadorId;
  final TipoMovimento tipo;
  final int quantidadeMilli;
  final int? motivoId;
  final int? custoEstimadoCentimos;
  final DateTime registadoEm;
  const MovimentoInventario({required this.id, required this.itemId,
    required this.utilizadorId, required this.tipo, required this.quantidadeMilli,
    this.motivoId, this.custoEstimadoCentimos, required this.registadoEm});
  Json toJson() => {'id_movimento': id, 'id_item': itemId, 'id_utilizador': utilizadorId,
    'tipo': tipo.name, 'quantidade_milli': quantidadeMilli, 'id_motivo': motivoId,
    'custo_estimado_centimos': custoEstimadoCentimos, 'registado_em': registadoEm.toIso8601String()};
  factory MovimentoInventario.fromJson(Json j) => MovimentoInventario(
    id: j['id_movimento'] as int, itemId: j['id_item'] as int,
    utilizadorId: j['id_utilizador'] as int, tipo: TipoMovimento.values.byName(j['tipo'] as String),
    quantidadeMilli: j['quantidade_milli'] as int, motivoId: j['id_motivo'] as int?,
    custoEstimadoCentimos: j['custo_estimado_centimos'] as int?,
    registadoEm: DateTime.parse(j['registado_em'] as String));
}

class ListaCompras {
  final int id;
  final int familiaId;
  final int criadoPor;
  final String titulo;
  final DateTime criadaEm;
  const ListaCompras({required this.id, required this.familiaId,
    required this.criadoPor, required this.titulo, required this.criadaEm});
  Json toJson() => {'id_lista': id, 'id_familia': familiaId, 'criado_por': criadoPor,
    'titulo': titulo, 'criada_em': criadaEm.toIso8601String()};
  factory ListaCompras.fromJson(Json j) => ListaCompras(id: j['id_lista'] as int,
    familiaId: j['id_familia'] as int, criadoPor: j['criado_por'] as int,
    titulo: j['titulo'] as String, criadaEm: DateTime.parse(j['criada_em'] as String));
}

class ItemListaCompras {
  final int id;
  final int listaId;
  final int produtoId;
  final int quantidadeMilli;
  final bool comprado;
  const ItemListaCompras({required this.id, required this.listaId,
    required this.produtoId, required this.quantidadeMilli, this.comprado = false});
  ItemListaCompras setComprado(bool value) => ItemListaCompras(id: id,
    listaId: listaId, produtoId: produtoId, quantidadeMilli: quantidadeMilli, comprado: value);
  Json toJson() => {'id_item_lista': id, 'id_lista': listaId, 'id_produto': produtoId,
    'quantidade_milli': quantidadeMilli, 'comprado': comprado};
  factory ItemListaCompras.fromJson(Json j) => ItemListaCompras(id: j['id_item_lista'] as int,
    listaId: j['id_lista'] as int, produtoId: j['id_produto'] as int,
    quantidadeMilli: j['quantidade_milli'] as int, comprado: j['comprado'] as bool);
}

/// Alerta derivado do lote. Nesta versão só aparece dentro da aplicação.
class AlertaValidade {
  final ItemInventario item;
  final int diasRestantes;
  final bool lido;
  const AlertaValidade(this.item, this.diasRestantes, this.lido);
  String get descricao {
    if (diasRestantes < 0) return 'Data ultrapassada há ${-diasRestantes} dia(s)';
    if (diasRestantes == 0) return 'Data indicada: hoje';
    if (diasRestantes == 1) return 'Data indicada: amanhã';
    return 'Data indicada: daqui a $diasRestantes dias';
  }
}
