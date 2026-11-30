import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../core/formatters.dart';
import '../data/app_repository.dart';
import '../data/app_state.dart';
import '../data/demo_seed.dart';
import '../domain/models.dart';
import '../domain/validade_service.dart';

/// Coordena casos de uso, autorização local e gravação de uma alteração completa.
/// Não constitui uma barreira de segurança: o modo é deliberadamente local/demo.
class AppController extends ChangeNotifier {
  final AppRepository repository;
  final DateTime Function() clock;
  final ValidadeService validadeService = const ValidadeService();
  late AppState _state;
  bool initialized = false;
  bool saving = false;

  AppController(this.repository, {DateTime Function()? clock})
      : clock = clock ?? DateTime.now;

  Future<void> initialize() async {
    final loaded = await repository.load();
    _state = loaded ?? createDemoState(now: clock());
    _state.validate();
    if (loaded == null) await repository.save(_state);
    initialized = true;
    notifyListeners();
  }

  List<Utilizador> get users => List.unmodifiable(_state.utilizadores);
  List<Categoria> get categories => List.unmodifiable(_state.categorias);
  List<Produto> get products => List.unmodifiable(_state.produtos);
  List<MotivoDesperdicio> get reasons => List.unmodifiable(_state.motivos);
  Utilizador? get user => _state.utilizadorAtualId == null ? null
      : _state.utilizadores.firstWhere((u) => u.id == _state.utilizadorAtualId);
  MembroFamilia? get member => _memberOf(_state);
  Familia? get family => member == null ? null
      : _state.familias.firstWhere((f) => f.id == member!.familiaId);
  bool get canEdit => member?.podeEditar ?? false;
  bool get isAdmin => member?.podeGerirMembros ?? false;
  int get alertDays => _state.diasAlerta;
  List<MembroFamilia> get members => _state.membros
      .where((m) => m.familiaId == family?.id && m.ativo).toList(growable: false);
  List<Convite> get invites => _state.convites
      .where((c) => c.familiaId == family?.id).toList(growable: false);
  List<LocalArmazenamento> get locations => _state.locais
      .where((l) => l.familiaId == family?.id).toList(growable: false);
  List<ItemInventario> get lots => _state.inventario
      .where((i) => i.familiaId == family?.id).toList(growable: false);
  List<ListaCompras> get shoppingLists => _state.listas
      .where((l) => l.familiaId == family?.id).toList(growable: false);
  List<ItemListaCompras> get shoppingItems {
    final ids = shoppingLists.map((l) => l.id).toSet();
    return _state.compras.where((c) => ids.contains(c.listaId)).toList(growable: false);
  }
  List<MovimentoInventario> get movements {
    final ids = lots.map((i) => i.id).toSet();
    final result = _state.movimentos.where((m) => ids.contains(m.itemId)).toList();
    result.sort((a, b) => b.registadoEm.compareTo(a.registadoEm));
    return result;
  }
  List<AlertaValidade> get alerts {
    final now = clock();
    final result = lots.where((i) => validadeService.deveAlertar(i, now, alertDays))
      .map((i) => AlertaValidade(i, validadeService.diasAte(i.validade!, now),
        _state.alertasLidos.contains(validadeService.chaveLeitura(user!.id, i)))).toList();
    result.sort((a, b) => a.diasRestantes.compareTo(b.diasRestantes));
    return result;
  }
  int get pendingPurchases => shoppingItems.where((i) => !i.comprado).length;
  int? get knownWasteCost {
    final known = movements.where((m) => m.tipo == TipoMovimento.desperdicio &&
      m.custoEstimadoCentimos != null).toList();
    if (known.isEmpty) return null;
    return known.fold<int>(0, (n, m) => n + m.custoEstimadoCentimos!);
  }

  Produto product(int id) => _state.produtos.firstWhere((p) => p.id == id);
  Utilizador userById(int id) => _state.utilizadores.firstWhere((p) => p.id == id);
  String locationName(int id) => _state.locais.firstWhere((l) => l.id == id).nome;
  String categoryName(int id) => _state.categorias.firstWhere((c) => c.id == id).nome;
  String reasonName(int? id) => id == null ? ''
      : _state.motivos.firstWhere((m) => m.id == id).descricao;
  ItemInventario? findLot(int id) {
    for (final i in lots) { if (i.id == id) return i; }
    return null;
  }
  bool hasOutflow(int id) => movements.any((m) => m.itemId == id && m.tipo != TipoMovimento.entrada);

  MembroFamilia? _memberOf(AppState s) {
    for (final m in s.membros) {
      if (m.utilizadorId == s.utilizadorAtualId && m.ativo) return m;
    }
    return null;
  }
  MembroFamilia _require(AppState s, {bool admin = false}) {
    final m = _memberOf(s);
    if (m == null || !(admin ? m.podeGerirMembros : m.podeEditar)) {
      throw DomainException(admin ? 'Esta operação é reservada ao administrador.'
        : 'Este perfil só pode consultar os dados.');
    }
    return m;
  }
  int _next(Iterable<int> values) => values.fold<int>(0, (a, b) => a > b ? a : b) + 1;
  void _text(String value, int maximum, String label) {
    if (value.trim().isEmpty || value.trim().length > maximum) {
      throw DomainException('$label deve ter entre 1 e $maximum caracteres.');
    }
  }

  /// A alteração incide numa cópia. Só se publica na interface após guardar.
  /// O bloqueio evita submissões concorrentes dentro desta instância local.
  Future<void> _change(void Function(AppState) operation) async {
    if (saving) throw const DomainException('Há uma gravação em curso. Tenta novamente.');
    saving = true;
    notifyListeners();
    try {
      final candidate = _state.clone();
      operation(candidate);
      candidate.validate();
      await repository.save(candidate);
      _state = candidate;
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  Future<void> selectDemoUser(int? id) => _change((s) {
    if (id != null && !s.utilizadores.any((u) => u.id == id)) {
      throw const DomainException('Perfil não encontrado.');
    }
    if (id != null && !s.membros.any((m) => m.utilizadorId == id && m.ativo)) {
      throw const DomainException('Este perfil não tem uma adesão ativa.');
    }
    s.utilizadorAtualId = id;
  });

  Future<void> createDemoProfile({required String name, required String email,
    required String familyName, String inviteCode = ''}) => _change((s) {
    _text(name, 120, 'O nome');
    final normalizedEmail = email.trim().toLowerCase();
    if (!AppFormat.validEmail(normalizedEmail) || normalizedEmail.length > 190) {
      throw const DomainException('Indica um email válido de demonstração.');
    }
    if (s.utilizadores.any((u) => u.email.toLowerCase() == normalizedEmail)) {
      throw const DomainException('Já existe um perfil local com esse email.');
    }
    final id = _next(s.utilizadores.map((u) => u.id));
    final now = clock();
    int familyId;
    bool admin;
    bool editor;
    if (inviteCode.trim().isNotEmpty) {
      final index = s.convites.indexWhere((c) => c.codigo == inviteCode.trim().toUpperCase());
      if (index < 0) throw const DomainException('O convite não existe neste dispositivo.');
      final invitation = s.convites[index];
      if (!invitation.disponivel(now) || invitation.emailDestino != normalizedEmail) {
        throw const DomainException('O convite expirou, já foi aceite ou pertence a outro email.');
      }
      familyId = invitation.familiaId; admin = false; editor = invitation.permiteEdicao;
      s.convites[index] = invitation.aceitar();
    } else {
      _text(familyName, 120, 'O nome da família');
      familyId = _next(s.familias.map((f) => f.id)); admin = true; editor = true;
      s.familias.add(Familia(id: familyId, nome: familyName.trim(), criadoPor: id, criadoEm: now));
      for (final name in ['Frigorífico', 'Congelador', 'Despensa', 'Armário da cozinha']) {
        s.locais.add(LocalArmazenamento(_next(s.locais.map((l) => l.id)), familyId, name));
      }
      s.listas.add(ListaCompras(id: _next(s.listas.map((l) => l.id)), familiaId: familyId,
        criadoPor: id, titulo: 'Compras da semana', criadaEm: now));
    }
    s.utilizadores.add(Utilizador(id: id, nome: name.trim(), email: normalizedEmail, criadoEm: now));
    s.membros.add(MembroFamilia(id: _next(s.membros.map((m) => m.id)),
      familiaId: familyId, utilizadorId: id, administrador: admin,
      permiteEdicao: editor, aderiuEm: now));
    s.utilizadorAtualId = id;
  });

  Future<void> inviteMember(String email, bool allowEdit) => _change((s) {
    final me = _require(s, admin: true);
    final normalized = email.trim().toLowerCase();
    if (!AppFormat.validEmail(normalized) || normalized.length > 190) {
      throw const DomainException('Indica um email válido.');
    }
    if (s.utilizadores.any((u) => u.email == normalized)) {
      throw const DomainException('Este email já pertence a um perfil local.');
    }
    if (s.convites.any((c) => c.emailDestino == normalized && c.disponivel(clock()))) {
      throw const DomainException('Já existe um convite pendente para esse email.');
    }
    String code;
    do {
      code = 'CC-${List.generate(8, (_) => 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'[Random.secure().nextInt(32)]).join()}';
    } while (s.convites.any((c) => c.codigo == code));
    s.convites.add(Convite(id: _next(s.convites.map((c) => c.id)), familiaId: me.familiaId,
      convidadoPor: me.utilizadorId, emailDestino: normalized, codigo: code,
      permiteEdicao: allowEdit, expiraEm: clock().add(const Duration(days: 7))));
  });

  Future<void> setMemberPermission(int id, bool value) => _change((s) {
    final me = _require(s, admin: true);
    final index = s.membros.indexWhere((m) => m.id == id && m.familiaId == me.familiaId);
    if (index < 0) throw const DomainException('Membro não encontrado.');
    if (s.membros[index].administrador) {
      throw const DomainException('O administrador mantém a autorização de edição.');
    }
    s.membros[index] = s.membros[index].withPermission(value);
  });

  Future<void> addLocation(String name) => _change((s) {
    final me = _require(s); _text(name, 100, 'O nome do local');
    if (s.locais.any((l) => l.familiaId == me.familiaId &&
      l.nome.toLowerCase() == name.trim().toLowerCase())) {
      throw const DomainException('Já existe um local com esse nome.');
    }
    s.locais.add(LocalArmazenamento(_next(s.locais.map((l) => l.id)), me.familiaId, name.trim()));
  });

  Produto _findOrCreateProduct(AppState s, String name, int category, UnidadeMedida unit) {
    _text(name, 150, 'O nome do alimento');
    if (!s.categorias.any((c) => c.id == category)) throw const DomainException('Categoria inválida.');
    for (final p in s.produtos) {
      if (p.nome.toLowerCase() == name.trim().toLowerCase() &&
        p.unidade == unit && p.categoriaId == category) return p;
    }
    final p = Produto(id: _next(s.produtos.map((p) => p.id)),
      categoriaId: category, nome: name.trim(), unidade: unit);
    s.produtos.add(p); return p;
  }

  Future<void> addLot({required String name, required int category,
    required UnidadeMedida unit, required int location, required int quantity,
    DateTime? expiry, int? price}) => _change((s) {
    final me = _require(s);
    if (quantity <= 0 || quantity > 9999999999) throw const DomainException('Quantidade inválida.');
    if (price != null && (price < 0 || price > 9999999999)) throw const DomainException('Preço inválido.');
    if (!s.locais.any((l) => l.id == location && l.familiaId == me.familiaId)) {
      throw const DomainException('O local tem de pertencer à tua família.');
    }
    final product = _findOrCreateProduct(s, name, category, unit);
    final id = _next(s.inventario.map((i) => i.id));
    final now = clock();
    s.inventario.add(ItemInventario(id: id, familiaId: me.familiaId,
      produtoId: product.id, localId: location, registadoPor: me.utilizadorId,
      quantidadeMilli: quantity, quantidadeInicialMilli: quantity,
      validade: expiry == null ? null : DateTime(expiry.year, expiry.month, expiry.day),
      precoTotalCentimos: price, criadoEm: now));
    s.movimentos.add(MovimentoInventario(id: _next(s.movimentos.map((m) => m.id)),
      itemId: id, utilizadorId: me.utilizadorId, tipo: TipoMovimento.entrada,
      quantidadeMilli: quantity, registadoEm: now));
  });

  Future<void> editLot(int id, {required int location, required DateTime? expiry,
    required int? price}) => _change((s) {
    final me = _require(s);
    final index = s.inventario.indexWhere((i) => i.id == id && i.familiaId == me.familiaId);
    if (index < 0) throw const DomainException('Lote não encontrado.');
    if (!s.locais.any((l) => l.id == location && l.familiaId == me.familiaId)) {
      throw const DomainException('Local inválido para esta família.');
    }
    if (price != null && (price < 0 || price > 9999999999)) throw const DomainException('Preço inválido.');
    final old = s.inventario[index];
    final used = s.movimentos.any((m) => m.itemId == id && m.tipo != TipoMovimento.entrada);
    if (used && price != old.precoTotalCentimos) {
      throw const DomainException('O preço não pode mudar depois de registar consumo ou desperdício.');
    }
    s.inventario[index] = old.atualizarDados(local: location, data: expiry, preco: price);
  });

  Future<void> recordMovement(int itemId, TipoMovimento type, int quantity, {int? reasonId}) =>
      _change((s) {
    final me = _require(s);
    if (type == TipoMovimento.entrada) throw const DomainException('Regista uma nova entrada como lote.');
    if (type == TipoMovimento.desperdicio && !s.motivos.any((r) => r.id == reasonId)) {
      throw const DomainException('Seleciona um motivo de desperdício.');
    }
    if (type != TipoMovimento.desperdicio && reasonId != null) {
      throw const DomainException('O consumo não tem motivo de desperdício.');
    }
    final index = s.inventario.indexWhere((i) => i.id == itemId && i.familiaId == me.familiaId);
    if (index < 0) throw const DomainException('Alimento não encontrado nesta família.');
    final old = s.inventario[index];
    s.inventario[index] = old.retirar(quantity);
    s.movimentos.add(MovimentoInventario(id: _next(s.movimentos.map((m) => m.id)),
      itemId: itemId, utilizadorId: me.utilizadorId, tipo: type,
      quantidadeMilli: quantity, motivoId: reasonId,
      custoEstimadoCentimos: old.custoEstimado(quantity), registadoEm: clock()));
  });

  Future<void> removeUnchangedLot(int id) => _change((s) {
    final me = _require(s);
    if (!s.inventario.any((i) => i.id == id && i.familiaId == me.familiaId)) {
      throw const DomainException('Lote não encontrado.');
    }
    if (s.movimentos.any((m) => m.itemId == id && m.tipo != TipoMovimento.entrada)) {
      throw const DomainException('Não podes eliminar um lote com consumo ou desperdício registado.');
    }
    s.movimentos.removeWhere((m) => m.itemId == id);
    s.inventario.removeWhere((i) => i.id == id);
  });

  Future<void> createShoppingList(String title) => _change((s) {
    final me = _require(s); _text(title, 120, 'O título');
    s.listas.add(ListaCompras(id: _next(s.listas.map((l) => l.id)), familiaId: me.familiaId,
      criadoPor: me.utilizadorId, titulo: title.trim(), criadaEm: clock()));
  });
  Future<void> addShoppingItem({required int listId, required String name,
    required int category, required UnidadeMedida unit, required int quantity}) => _change((s) {
    final me = _require(s);
    if (quantity <= 0 || quantity > 9999999999) throw const DomainException('Quantidade inválida.');
    if (!s.listas.any((l) => l.id == listId && l.familiaId == me.familiaId)) {
      throw const DomainException('Lista de compras inválida.');
    }
    final product = _findOrCreateProduct(s, name, category, unit);
    s.compras.add(ItemListaCompras(id: _next(s.compras.map((i) => i.id)),
      listaId: listId, produtoId: product.id, quantidadeMilli: quantity));
  });
  Future<void> markBought(int id, bool value) => _change((s) {
    final me = _require(s);
    final index = s.compras.indexWhere((i) => i.id == id);
    if (index < 0) throw const DomainException('Produto da lista não encontrado.');
    final row = s.compras[index];
    if (!s.listas.any((l) => l.id == row.listaId && l.familiaId == me.familiaId)) {
      throw const DomainException('Sem acesso a esta lista.');
    }
    s.compras[index] = row.setComprado(value);
  });
  Future<void> removeShoppingItem(int id) => _change((s) {
    final me = _require(s);
    final index = s.compras.indexWhere((i) => i.id == id);
    if (index < 0) throw const DomainException('Produto não encontrado.');
    if (!s.listas.any((l) => l.id == s.compras[index].listaId && l.familiaId == me.familiaId)) {
      throw const DomainException('Sem acesso a esta lista.');
    }
    s.compras.removeAt(index);
  });
  Future<void> setAlertDays(int days) => _change((s) {
    if (![1, 3, 5, 7].contains(days)) throw const DomainException('Antecedência inválida.');
    s.diasAlerta = days;
  });
  Future<void> markAlertRead(int itemId) => _change((s) {
    final me = _memberOf(s);
    if (me == null) throw const DomainException('Seleciona um perfil.');
    final item = s.inventario.firstWhere((i) => i.id == itemId && i.familiaId == me.familiaId);
    s.alertasLidos.add(validadeService.chaveLeitura(me.utilizadorId, item));
  });

  void refreshDate() => notifyListeners();
  String exportDemoJson() => const JsonEncoder.withIndent('  ').convert(_state.toJson());
  Future<void> resetDemo() async {
    if (saving) throw const DomainException('Há uma gravação em curso.');
    saving = true; notifyListeners();
    try {
      final fresh = createDemoState(now: clock());
      await repository.save(fresh); _state = fresh;
    } finally { saving = false; notifyListeners(); }
  }
}
