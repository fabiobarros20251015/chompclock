/// Modelos e regras de negócio do painel da família ChompClock.
///
/// Este ficheiro não depende de Flutter nem de Supabase, facilitando os testes.
class LoteDashboard {
  const LoteDashboard({
    required this.id,
    required this.produto,
    required this.quantidade,
    required this.unidade,
    this.validade,
  });

  final int id;
  final String produto;
  final double quantidade;
  final String unidade;
  final DateTime? validade;

  /// Devolve a data de validade sem a componente horária.
  DateTime? get diaValidade => validade == null
      ? null
      : DateTime(validade!.year, validade!.month, validade!.day);
}

class ResumoDashboard {
  const ResumoDashboard({
    required this.totalLotesDisponiveis,
    required this.lotesAPrazo,
    required this.lotesExpirados,
    required this.artigosPorComprar,
    required this.lotesPrioritarios,
    required this.atualizadoEm,
  });

  final int totalLotesDisponiveis;
  final int lotesAPrazo;
  final int lotesExpirados;
  final int artigosPorComprar;
  final List<LoteDashboard> lotesPrioritarios;
  final DateTime atualizadoEm;
}

class CalculadoraDashboard {
  const CalculadoraDashboard._();

  /// Considera 'a expirar' os produtos com validade entre hoje e o fim
  /// do prazo escolhido, inclusive. Os já expirados contam à parte.
  /// Lotes sem quantidade disponível não entram nos indicadores.
  static ResumoDashboard calcular({
    required Iterable<LoteDashboard> lotes,
    required int artigosPorComprar,
    required DateTime agora,
    int diasAviso = 7,
  }) {
    if (diasAviso < 0) {
      throw ArgumentError.value(diasAviso, 'diasAviso');
    }
    if (artigosPorComprar < 0) {
      throw ArgumentError.value(artigosPorComprar, 'artigosPorComprar');
    }

    final hoje = DateTime(agora.year, agora.month, agora.day);
    final limite = DateTime(hoje.year, hoje.month, hoje.day + diasAviso);
    final ativos = lotes.where((lote) => lote.quantidade > 0).toList();
    final prioritarios = ativos.where((lote) {
      final validade = lote.diaValidade;
      return validade != null && !validade.isAfter(limite);
    }).toList()
      ..sort((a, b) {
        final cmp = a.diaValidade!.compareTo(b.diaValidade!);
        if (cmp != 0) return cmp;
        return a.produto.compareTo(b.produto);
      });

    final expirados = prioritarios
        .where((lote) => lote.diaValidade!.isBefore(hoje))
        .length;

    return ResumoDashboard(
      totalLotesDisponiveis: ativos.length,
      lotesAPrazo: prioritarios.length - expirados,
      lotesExpirados: expirados,
      artigosPorComprar: artigosPorComprar,
      lotesPrioritarios: List.unmodifiable(prioritarios),
      atualizadoEm: agora,
    );
  }
}
