import '../domain/models.dart';
import 'app_state.dart';

AppState createDemoState({DateTime? now}) {
  final n = now ?? DateTime.now();
  DateTime day(int offset) => DateTime(n.year, n.month, n.day + offset);
  final users = [
    Utilizador(id: 1, nome: 'Fábio', email: 'fabio@example.test', criadoEm: n),
    Utilizador(id: 2, nome: 'Diana', email: 'diana@example.test', criadoEm: n),
    Utilizador(id: 3, nome: 'Rui', email: 'rui@example.test', criadoEm: n),
    Utilizador(id: 4, nome: 'Pedro', email: 'pedro@example.test', criadoEm: n),
  ];
  final products = [
    const Produto(id: 1, categoriaId: 1, nome: 'Iogurtes naturais', unidade: UnidadeMedida.unidade),
    const Produto(id: 2, categoriaId: 1, nome: 'Leite meio-gordo', unidade: UnidadeMedida.l),
    const Produto(id: 3, categoriaId: 2, nome: 'Arroz agulha', unidade: UnidadeMedida.kg),
    const Produto(id: 4, categoriaId: 3, nome: 'Tomates', unidade: UnidadeMedida.g),
    const Produto(id: 5, categoriaId: 4, nome: 'Ervilhas congeladas', unidade: UnidadeMedida.g),
    const Produto(id: 6, categoriaId: 5, nome: 'Ovos', unidade: UnidadeMedida.unidade),
    const Produto(id: 7, categoriaId: 2, nome: 'Massa', unidade: UnidadeMedida.g),
    const Produto(id: 8, categoriaId: 3, nome: 'Maçãs', unidade: UnidadeMedida.kg),
    const Produto(id: 9, categoriaId: 2, nome: 'Pão', unidade: UnidadeMedida.unidade),
  ];
  ItemInventario lot(int id, int product, int local, int amount, int? days, int? cents) =>
      ItemInventario(id: id, familiaId: 1, produtoId: product, localId: local,
        registadoPor: 1, quantidadeMilli: amount, quantidadeInicialMilli: amount,
        validade: days == null ? null : day(days), precoTotalCentimos: cents, criadoEm: n);
  final lots = [lot(1, 1, 1, 6000, 1, 360), lot(2, 2, 1, 2000, 2, 220),
    lot(3, 3, 3, 1000, 180, 149), lot(4, 4, 1, 500000, -1, 180),
    lot(5, 5, 2, 500000, 90, 179), lot(6, 6, 1, 6000, 8, 219),
    lot(7, 7, 4, 500000, 240, 95), lot(8, 8, 3, 1500, null, null)];
  return AppState(
    utilizadores: users,
    familias: [Familia(id: 1, nome: 'Casa de demonstração', criadoPor: 1, criadoEm: n)],
    membros: [
      MembroFamilia(id: 1, familiaId: 1, utilizadorId: 1, administrador: true,
        permiteEdicao: true, aderiuEm: n),
      MembroFamilia(id: 2, familiaId: 1, utilizadorId: 2, permiteEdicao: true, aderiuEm: n),
      MembroFamilia(id: 3, familiaId: 1, utilizadorId: 3, permiteEdicao: false, aderiuEm: n),
      MembroFamilia(id: 4, familiaId: 1, utilizadorId: 4, permiteEdicao: true, aderiuEm: n),
    ], convites: [],
    categorias: [const Categoria(1, 'Laticínios'), const Categoria(2, 'Cereais e mercearia'),
      const Categoria(3, 'Fruta e legumes'), const Categoria(4, 'Congelados'),
      const Categoria(5, 'Ovos'), const Categoria(6, 'Outros')],
    locais: [const LocalArmazenamento(1, 1, 'Frigorífico'),
      const LocalArmazenamento(2, 1, 'Congelador'), const LocalArmazenamento(3, 1, 'Despensa'),
      const LocalArmazenamento(4, 1, 'Armário da cozinha')],
    produtos: products, inventario: lots,
    movimentos: lots.map((i) => MovimentoInventario(id: i.id, itemId: i.id,
      utilizadorId: 1, tipo: TipoMovimento.entrada, quantidadeMilli: i.quantidadeMilli,
      registadoEm: n)).toList(),
    motivos: [const MotivoDesperdicio(1, 'Alimento estragado'),
      const MotivoDesperdicio(2, 'Prazo ultrapassado'),
      const MotivoDesperdicio(3, 'Compra em excesso'),
      const MotivoDesperdicio(4, 'Sobras não utilizadas'),
      const MotivoDesperdicio(5, 'Outro motivo')],
    listas: [ListaCompras(id: 1, familiaId: 1, criadoPor: 1,
      titulo: 'Compras da semana', criadaEm: n)],
    compras: [const ItemListaCompras(id: 1, listaId: 1, produtoId: 6, quantidadeMilli: 6000),
      const ItemListaCompras(id: 2, listaId: 1, produtoId: 8, quantidadeMilli: 1000),
      const ItemListaCompras(id: 3, listaId: 1, produtoId: 9, quantidadeMilli: 1000)],
    alertasLidos: {},
  );
}
