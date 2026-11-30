import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:chompclock/application/app_controller.dart';
import 'package:chompclock/core/formatters.dart';
import 'package:chompclock/data/app_repository.dart';
import 'package:chompclock/data/app_state.dart';
import 'package:chompclock/data/demo_seed.dart';
import 'package:chompclock/domain/models.dart';
import 'package:chompclock/domain/validade_service.dart';

void main() {
  final now = DateTime(2026, 11, 10, 10, 30);
  late MemoryAppRepository repo;
  late AppController app;
  setUp(() async {
    repo = MemoryAppRepository(createDemoState(now: now));
    app = AppController(repo, clock: () => now);
    await app.initialize();
    await app.selectDemoUser(1);
  });
  tearDown(() => app.dispose());

  test('carrega perfis e dados fictícios', () {
    expect(app.users.length, 4);
    expect(app.lots.length, 8);
    expect(app.isAdmin, isTrue);
    expect(app.user!.nome, 'Fábio');
  });

  test('consumo parcial atualiza stock e histórico', () async {
    final before = app.movements.length;
    await app.recordMovement(1, TipoMovimento.consumo, 2000);
    expect(app.findLot(1)!.quantidadeMilli, 4000);
    expect(app.movements.length, before + 1);
    expect(app.movements.where((m) => m.tipo == TipoMovimento.consumo).single.utilizadorId, 1);
  });

  test('recusa consumo superior ao disponível', () async {
    final before = app.movements.length;
    await expectLater(app.recordMovement(1, TipoMovimento.consumo, 7000), throwsA(isA<DomainException>()));
    expect(app.findLot(1)!.quantidadeMilli, 6000);
    expect(app.movements.length, before);
  });

  test('recusa quantidade nula e negativa', () async {
    await expectLater(app.recordMovement(1, TipoMovimento.consumo, 0), throwsA(isA<DomainException>()));
    await expectLater(app.recordMovement(1, TipoMovimento.consumo, -1), throwsA(isA<DomainException>()));
  });

  test('desperdício exige motivo válido', () async {
    await expectLater(app.recordMovement(1, TipoMovimento.desperdicio, 1000), throwsA(isA<DomainException>()));
    await expectLater(app.recordMovement(1, TipoMovimento.desperdicio, 1000, reasonId: 999), throwsA(isA<DomainException>()));
  });

  test('consumo não aceita motivo de desperdício', () async {
    await expectLater(app.recordMovement(1, TipoMovimento.consumo, 1000, reasonId: 1), throwsA(isA<DomainException>()));
  });

  test('perda usa quantidade inicial, não quantidade restante', () async {
    await app.recordMovement(1, TipoMovimento.consumo, 4000);
    await app.recordMovement(1, TipoMovimento.desperdicio, 2000, reasonId: 3);
    expect(app.findLot(1)!.quantidadeMilli, 0);
    expect(app.knownWasteCost, 120);
    expect(app.alerts.any((a) => a.item.id == 1), isFalse);
  });

  test('preço desconhecido não é confundido com zero', () async {
    await app.recordMovement(8, TipoMovimento.desperdicio, 500, reasonId: 1);
    expect(app.knownWasteCost, isNull);
    expect(app.movements.where((m) => m.tipo == TipoMovimento.desperdicio).single.custoEstimadoCentimos, isNull);
  });

  test('quantidades decimais não acumulam erro binário no stock', () async {
    await app.recordMovement(3, TipoMovimento.consumo, 100);
    await app.recordMovement(3, TipoMovimento.consumo, 200);
    expect(app.findLot(3)!.quantidadeMilli, 700);
  });

  test('perfil de consulta não altera inventário nem compras', () async {
    await app.selectDemoUser(3);
    expect(app.canEdit, isFalse);
    await expectLater(app.recordMovement(1, TipoMovimento.consumo, 1000), throwsA(isA<DomainException>()));
    await expectLater(app.markBought(1, true), throwsA(isA<DomainException>()));
    await expectLater(app.addLocation('Garagem'), throwsA(isA<DomainException>()));
  });

  test('administrador concede edição e membro passa a registar', () async {
    await app.setMemberPermission(3, true);
    await app.selectDemoUser(3);
    await app.recordMovement(1, TipoMovimento.consumo, 1000);
    expect(app.findLot(1)!.quantidadeMilli, 5000);
  });

  test('membro editor não gere permissões', () async {
    await app.selectDemoUser(2);
    await expectLater(app.setMemberPermission(3, true), throwsA(isA<DomainException>()));
  });

  test('falha de persistência não publica alteração parcial', () async {
    repo.failWrites = true;
    await expectLater(app.recordMovement(1, TipoMovimento.consumo, 1000), throwsStateError);
    expect(app.findLot(1)!.quantidadeMilli, 6000);
    expect(app.saving, isFalse);
  });

  test('carregamento posterior mantém dados e perfil', () async {
    await app.recordMovement(1, TipoMovimento.consumo, 1000);
    final reopened = AppController(repo, clock: () => now);
    await reopened.initialize();
    expect(reopened.findLot(1)!.quantidadeMilli, 5000);
    expect(reopened.user!.id, 1);
    reopened.dispose();
  });

  test('datas ultrapassadas ficam em alerta, sem saída automática', () {
    expect(app.alerts.any((a) => a.item.id == 4 && a.diasRestantes == -1), isTrue);
    expect(app.findLot(4)!.quantidadeMilli, 500000);
    expect(app.alerts.any((a) => a.item.id == 8), isFalse);
  });

  test('marcação de leitura distingue utilizadores', () async {
    await app.markAlertRead(1);
    expect(app.alerts.firstWhere((a) => a.item.id == 1).lido, isTrue);
    await app.selectDemoUser(2);
    expect(app.alerts.firstWhere((a) => a.item.id == 1).lido, isFalse);
  });

  test('nova família não vê lotes da anterior', () async {
    await app.createDemoProfile(name: 'Teste', email: 'teste@example.test', familyName: 'Outra casa');
    expect(app.lots, isEmpty);
    expect(app.shoppingItems, isEmpty);
    await expectLater(app.recordMovement(1, TipoMovimento.consumo, 1000), throwsA(isA<DomainException>()));
  });

  test('não é permitido usar local de outra família', () async {
    await app.createDemoProfile(name: 'Teste', email: 'outro@example.test', familyName: 'Outra casa');
    await expectLater(app.addLot(name: 'Leite', category: 1, unit: UnidadeMedida.l,
      location: 1, quantity: 1000), throwsA(isA<DomainException>()));
  });

  test('convite associa novo perfil e aplica permissão', () async {
    await app.inviteMember('convidado@example.test', false);
    final code = app.invites.single.codigo;
    await app.createDemoProfile(name: 'Convidado', email: 'convidado@example.test',
      familyName: '', inviteCode: code);
    expect(app.family!.id, 1);
    expect(app.canEdit, isFalse);
    expect(app.lots.length, 8);
  });

  test('convite recusa email diferente', () async {
    await app.inviteMember('destino@example.test', true);
    final code = app.invites.single.codigo;
    await expectLater(app.createDemoProfile(name: 'Outro', email: 'outro@example.test',
      familyName: '', inviteCode: code), throwsA(isA<DomainException>()));
    expect(app.users.length, 4);
    expect(app.invites.single.estado, 'pendente');
  });

  test('convite expirado é recusado', () async {
    await app.inviteMember('expirado@example.test', true);
    final code = app.invites.single.codigo;
    final later = AppController(repo, clock: () => now.add(const Duration(days: 8)));
    await later.initialize();
    await expectLater(later.createDemoProfile(name: 'Teste', email: 'expirado@example.test',
      familyName: '', inviteCode: code), throwsA(isA<DomainException>()));
    later.dispose();
  });

  test('mesmo produto em dois lotes mantém validades independentes', () async {
    await app.addLot(name: 'Iogurtes naturais', category: 1, unit: UnidadeMedida.unidade,
      location: 1, quantity: 4000, expiry: now.add(const Duration(days: 10)), price: 240);
    expect(app.lots.where((i) => i.produtoId == 1).length, 2);
    expect(app.findLot(1)!.quantidadeMilli, 6000);
  });

  test('comprado não adiciona automaticamente ao inventário', () async {
    final count = app.lots.length;
    await app.markBought(1, true);
    expect(app.shoppingItems.firstWhere((i) => i.id == 1).comprado, isTrue);
    expect(app.lots.length, count);
  });

  test('lote com movimentos não é eliminado nem revalorizado', () async {
    await app.recordMovement(1, TipoMovimento.consumo, 1000);
    await expectLater(app.removeUnchangedLot(1), throwsA(isA<DomainException>()));
    await expectLater(app.editLot(1, location: 1, expiry: null, price: 999), throwsA(isA<DomainException>()));
  });

  test('eliminação de registo novo remove apenas a sua entrada', () async {
    await app.removeUnchangedLot(1);
    expect(app.findLot(1), isNull);
    expect(app.movements.any((m) => m.itemId == 1), isFalse);
  });

  test('serialização JSON conserva as relações', () {
    final json = jsonDecode(app.exportDemoJson()) as Map<String, dynamic>;
    final state = AppState.fromJson(json);
    expect(state.inventario.length, 8);
    expect(state.membros[2].permiteEdicao, isFalse);
  });

  test('cálculo de dias não depende das horas', () {
    const service = ValidadeService();
    expect(service.diasAte(DateTime(2026, 10, 25), DateTime(2026, 10, 24, 23, 59)), 1);
    expect(service.diasAte(DateTime(2026, 11, 10), DateTime(2026, 11, 10, 23, 59)), 0);
  });

  test('validação e apresentação de quantidades e euros', () {
    expect(AppFormat.parseFixed('1,250'), 1250);
    expect(AppFormat.parseFixed('0.125'), 125);
    expect(AppFormat.parseFixed('1,2345'), isNull);
    expect(AppFormat.parseFixed('-1'), isNull);
    expect(AppFormat.parseFixed('NaN'), isNull);
    expect(AppFormat.parseFixed('3,60', places: 2), 360);
    expect(AppFormat.quantity(1250), '1,25');
    expect(AppFormat.money(120), '1,20 €');
  });
}
