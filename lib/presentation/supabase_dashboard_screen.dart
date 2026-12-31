import 'package:flutter/material.dart';

import '../domain/dashboard_summary.dart';
import '../services/dashboard_familia_service.dart';
import '../services/custos_familia_service.dart';
import 'supabase_estatisticas_screen.dart';

/// Painel inicial dos dados reais de uma família.
///
/// Os construtores opcionais permitem integrar os ecrãs já existentes
/// sem presumir os nomes das classes da versão instalada no dispositivo.
class SupabaseDashboardScreen extends StatefulWidget {
  const SupabaseDashboardScreen({
    super.key,
    required this.idFamilia,
    required this.nomeFamilia,
    this.abrirInventario,
    this.abrirCompras,
    this.abrirAlertas,
  });

  final int idFamilia;
  final String nomeFamilia;
  final WidgetBuilder? abrirInventario;
  final WidgetBuilder? abrirCompras;
  final WidgetBuilder? abrirAlertas;

  @override
  State<SupabaseDashboardScreen> createState() =>
      _SupabaseDashboardScreenState();
}

class _SupabaseDashboardScreenState extends State<SupabaseDashboardScreen> {
  late Future<ResumoDashboard> _carregamento;
  late Future<ResumoCustosFamilia> _custos;
  final DashboardFamiliaService _service = DashboardFamiliaService();
  final CustosFamiliaService _custosService = CustosFamiliaService();

  static const Color _fundo = Color(0xFFF7F8F9);
  static const Color _primaria = Color(0xFF525B66);
  static const Color _texto = Color(0xFF252A30);
  static const Color _secundaria = Color(0xFF707781);

  @override
  void initState() {
    super.initState();
    _atualizar();
  }

  void _atualizar() {
    _carregamento = _service.carregarResumo(idFamilia: widget.idFamilia);
    _custos = _custosService.carregar(widget.idFamilia);
  }

  Future<void> _recarregar() async {
    setState(_atualizar);
    try {
      await _carregamento;
    } catch (_) {
      // O FutureBuilder apresenta o erro num bloco de recuperação.
    }
  }

  Future<void> _abrir(WidgetBuilder builder) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: builder),
    );
    if (mounted) await _recarregar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _fundo,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text('ChompClock'),
        actions: [
          IconButton(
            tooltip: 'Atualizar painel',
            icon: const Icon(Icons.refresh),
            onPressed: _recarregar,
          ),
        ],
      ),
      body: FutureBuilder<ResumoDashboard>(
        future: _carregamento,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, size: 38),
                    const SizedBox(height: 12),
                    const Text(
                      'Não foi possível carregar o painel.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: _secundaria),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _recarregar,
                      child: const Text('Tentar novamente'),
                    ),
                  ],
                ),
              ),
            );
          }
          final resumo = snapshot.data!;
          return RefreshIndicator(
            onRefresh: _recarregar,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'Visão geral da família',
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                    color: _texto,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  widget.nomeFamilia,
                  style: const TextStyle(fontSize: 14, color: _secundaria),
                ),
                const SizedBox(height: 24),
                GridView.count(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.35,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _Indicador(
                      valor: resumo.totalLotesDisponiveis,
                      titulo: 'Lotes disponíveis',
                      icone: Icons.inventory_2_outlined,
                    ),
                    _Indicador(
                      valor: resumo.lotesAPrazo,
                      titulo: 'A expirar em 7 dias',
                      icone: Icons.event_outlined,
                    ),
                    _Indicador(
                      valor: resumo.lotesExpirados,
                      titulo: 'Prazo ultrapassado',
                      icone: Icons.warning_amber_outlined,
                    ),
                    _Indicador(
                      valor: resumo.artigosPorComprar,
                      titulo: 'Artigos por comprar',
                      icone: Icons.shopping_basket_outlined,
                    ),
                  ],
                ),
                const SizedBox(height: 26),
                FutureBuilder<ResumoCustosFamilia>(
                  future: _custos,
                  builder: (context, custosSnapshot) {
                    if (custosSnapshot.connectionState != ConnectionState.done) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    if (custosSnapshot.hasError) {
                      return const Padding(
                        padding: EdgeInsets.only(bottom: 12),
                        child: Text(
                          'Indicadores de custos indisponíveis. '
                          'Confirma o SQL da versão 0.9 no Supabase.',
                          style: TextStyle(color: _secundaria, fontSize: 12),
                        ),
                      );
                    }
                    return _ResumoCustosCard(custos: custosSnapshot.data!);
                  },
                ),
                const SizedBox(height: 26),
                _BotaoAcesso(
                  icone: Icons.bar_chart_outlined,
                  titulo: 'Estatísticas de consumo e desperdício',
                  onTap: () => _abrir(
                    (_) => SupabaseEstatisticasScreen(
                      idFamilia: widget.idFamilia,
                      nomeFamilia: widget.nomeFamilia,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Alimentos prioritários',
                  style: TextStyle(
                    color: _texto,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Expirados e com validade nos próximos 7 dias',
                  style: TextStyle(color: _secundaria, fontSize: 12),
                ),
                const SizedBox(height: 14),
                if (resumo.lotesPrioritarios.isEmpty)
                  const _BlocoVazio()
                else
                  ...resumo.lotesPrioritarios.take(8).map(
                        (lote) => _LinhaPrioritaria(lote: lote),
                      ),
                if (resumo.lotesPrioritarios.length > 8)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'A mostrar 8 de ${resumo.lotesPrioritarios.length} lotes prioritários.',
                      style: const TextStyle(color: _secundaria, fontSize: 12),
                    ),
                  ),
                const SizedBox(height: 26),
                if (widget.abrirInventario != null ||
                    widget.abrirCompras != null ||
                    widget.abrirAlertas != null) ...[
                  const Text(
                    'Acessos rápidos',
                    style: TextStyle(
                      color: _texto,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (widget.abrirInventario != null)
                    _BotaoAcesso(
                      icone: Icons.inventory_2_outlined,
                      titulo: 'Abrir inventário',
                      onTap: () => _abrir(widget.abrirInventario!),
                    ),
                  if (widget.abrirCompras != null)
                    _BotaoAcesso(
                      icone: Icons.shopping_cart_outlined,
                      titulo: 'Abrir listas de compras',
                      onTap: () => _abrir(widget.abrirCompras!),
                    ),
                  if (widget.abrirAlertas != null)
                    _BotaoAcesso(
                      icone: Icons.notifications_none,
                      titulo: 'Consultar alertas',
                      onTap: () => _abrir(widget.abrirAlertas!),
                    ),
                ],
                const SizedBox(height: 20),
                Text(
                  'Atualizado às ${TimeOfDay.fromDateTime(resumo.atualizadoEm).format(context)}',
                  style: const TextStyle(color: _secundaria, fontSize: 12),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Indicador extends StatelessWidget {
  const _Indicador({
    required this.valor,
    required this.titulo,
    required this.icone,
  });
  final int valor;
  final String titulo;
  final IconData icone;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icone, color: _SupabaseDashboardScreenState._primaria, size: 22),
          Text(
            '$valor',
            style: const TextStyle(
              color: _SupabaseDashboardScreenState._texto,
              fontWeight: FontWeight.bold,
              fontSize: 27,
            ),
          ),
          Text(
            titulo,
            maxLines: 2,
            style: const TextStyle(
              fontSize: 12,
              color: _SupabaseDashboardScreenState._secundaria,
            ),
          ),
        ],
      ),
    );
  }
}

class _BlocoVazio extends StatelessWidget {
  const _BlocoVazio();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        children: [
          Icon(Icons.check_circle_outline, color: Color(0xFF525B66)),
          SizedBox(width: 14),
          Expanded(
            child: Text('Sem alimentos com validade próxima ou ultrapassada.'),
          ),
        ],
      ),
    );
  }
}

class _LinhaPrioritaria extends StatelessWidget {
  const _LinhaPrioritaria({required this.lote});
  final LoteDashboard lote;

  String get _estado {
    final hoje = DateTime.now();
    final dia = DateTime(hoje.year, hoje.month, hoje.day);
    final validade = lote.diaValidade!;
    final diferenca = DateTime.utc(validade.year, validade.month, validade.day)
        .difference(DateTime.utc(dia.year, dia.month, dia.day))
        .inDays;
    if (diferenca < 0) {
      final dias = -diferenca;
      return 'Expirado há $dias ${dias == 1 ? 'dia' : 'dias'}';
    }
    if (diferenca == 0) return 'Expira hoje';
    if (diferenca == 1) return 'Expira amanhã';
    return 'Expira em $diferenca dias';
  }

  String get _quantidade {
    final n = lote.quantidade;
    final formatado = n == n.roundToDouble()
        ? n.toInt().toString()
        : n.toStringAsFixed(2).replaceAll(RegExp(r'0+$'), '')
            .replaceAll(RegExp(r'\.$'), '');
    return '$formatado ${lote.unidade}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.schedule, color: Color(0xFF525B66)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lote.produto,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$_quantidade · $_estado',
                  style: const TextStyle(
                    color: Color(0xFF707781),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BotaoAcesso extends StatelessWidget {
  const _BotaoAcesso({
    required this.icone,
    required this.titulo,
    required this.onTap,
  });

  final IconData icone;
  final String titulo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: OutlinedButton.icon(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF525B66),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        ),
        icon: Icon(icone),
        label: Align(alignment: Alignment.centerLeft, child: Text(titulo)),
      ),
    );
  }
}


/// Indicadores aproximados, calculados apenas a partir de preços preenchidos.
class _ResumoCustosCard extends StatelessWidget {
  const _ResumoCustosCard({required this.custos});

  final ResumoCustosFamilia custos;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text('Custos registados', style: TextStyle(
        color: Color(0xFF252A30),
        fontSize: 18,
        fontWeight: FontWeight.bold,
      )),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: _BlocoCusto(
          icon: Icons.receipt_long_outlined,
          rotulo: 'Preço dos lotes',
          valor: ResumoCustosFamilia.euros(custos.valorRegistado),
        )),
        const SizedBox(width: 12),
        Expanded(child: _BlocoCusto(
          icon: Icons.delete_outline,
          rotulo: 'Desperdício estimado',
          valor: ResumoCustosFamilia.euros(custos.perdaEstimada),
        )),
      ]),
      const SizedBox(height: 10),
      Text(
        '${custos.lotesComPreco} de ${custos.totalLotes} lotes têm preço registado. '
        'A perda é estimada com base nos movimentos de entrada e desperdício.',
        style: const TextStyle(color: Color(0xFF707781), fontSize: 12),
      ),
    ],
  );
}

class _BlocoCusto extends StatelessWidget {
  const _BlocoCusto({
    required this.icon,
    required this.rotulo,
    required this.valor,
  });

  final IconData icon;
  final String rotulo;
  final String valor;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 22, color: const Color(0xFF525B66)),
        const SizedBox(height: 10),
        Text(valor, style: const TextStyle(
          color: Color(0xFF252A30),
          fontSize: 19,
          fontWeight: FontWeight.bold,
        )),
        const SizedBox(height: 5),
        Text(rotulo, style: const TextStyle(
          color: Color(0xFF707781),
          fontSize: 12,
        )),
      ],
    ),
  );
}
