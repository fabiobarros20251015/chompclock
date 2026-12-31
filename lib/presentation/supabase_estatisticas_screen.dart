import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/estatisticas_familia.dart';
import '../services/estatisticas_familia_service.dart';

/// Estatísticas da família com períodos, motivos e cenário de poupança.
class SupabaseEstatisticasScreen extends StatefulWidget {
  const SupabaseEstatisticasScreen({
    super.key,
    required this.idFamilia,
    required this.nomeFamilia,
  });

  final int idFamilia;
  final String nomeFamilia;

  @override
  State<SupabaseEstatisticasScreen> createState() =>
      _SupabaseEstatisticasScreenState();
}

class _SupabaseEstatisticasScreenState
    extends State<SupabaseEstatisticasScreen> {
  static const _fundo = Color(0xFFF7F8F9);
  static const _texto = Color(0xFF252A30);
  static const _secundaria = Color(0xFF707781);
  static const _primaria = Color(0xFF525B66);

  final _service = EstatisticasFamiliaService();
  late Future<EstatisticasFamilia> _futuro;
  int _dias = 90;
  double _reducao = 0.50;

  @override
  void initState() {
    super.initState();
    _atualizar();
  }

  void _atualizar() {
    _futuro = _service.carregar(
      idFamilia: widget.idFamilia,
      ultimosDias: _dias,
    );
  }

  Future<void> _recarregar() async {
    setState(_atualizar);
    try {
      await _futuro;
    } catch (_) {
      // O FutureBuilder apresenta o erro na interface.
    }
  }

  void _alterarPeriodo(int dias) {
    if (dias == _dias) return;
    setState(() {
      _dias = dias;
      _atualizar();
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: _fundo,
        appBar: AppBar(
          title: const Text('Estatísticas'),
          actions: [
            IconButton(
              tooltip: 'Atualizar estatísticas',
              onPressed: _recarregar,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Consumo e desperdício',
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                        color: _texto,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      widget.nomeFamilia,
                      style: const TextStyle(color: _secundaria),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 9,
                      children: [
                        for (final dias in [30, 90, 365])
                          ChoiceChip(
                            label: Text('$dias dias'),
                            selected: _dias == dias,
                            onSelected: (_) => _alterarPeriodo(dias),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: FutureBuilder<EstatisticasFamilia>(
                  future: _futuro,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      final erro = snapshot.error;
                      final mensagem = erro is PostgrestException
                          ? erro.message
                          : 'Não foi possível carregar as estatísticas.';
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.error_outline, size: 38),
                              const SizedBox(height: 12),
                              Text(mensagem, textAlign: TextAlign.center),
                              const SizedBox(height: 14),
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
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _Indicador(
                                  icone: Icons.restaurant_outlined,
                                  titulo: 'Consumos registados',
                                  valor: '${resumo.consumos}',
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _Indicador(
                                  icone: Icons.delete_outline,
                                  titulo: 'Desperdícios registados',
                                  valor: '${resumo.desperdicios}',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _Indicador(
                                  icone: Icons.receipt_long_outlined,
                                  titulo: 'Valor consumido (est.)',
                                  valor: EstatisticasFamilia.euros(
                                    resumo.valorConsumido,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _Indicador(
                                  icone: Icons.euro_outlined,
                                  titulo: 'Valor desperdiçado (est.)',
                                  valor: EstatisticasFamilia.euros(
                                    resumo.valorDesperdicado,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text(
                            '${resumo.movimentosComPreco} de '
                            '${resumo.totalMovimentos} movimentos têm '
                            'um preço de referência. Os valores monetários '
                            'são estimativas parciais.',
                            style: const TextStyle(
                              color: _secundaria,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 24),
                          _Titulo('Evolução mensal'),
                          const SizedBox(height: 6),
                          const Text(
                            'Número de registos, sem somar kg, litros e unidades.',
                            style: TextStyle(color: _secundaria, fontSize: 12),
                          ),
                          const SizedBox(height: 12),
                          _GraficoMensal(serie: resumo.serie),
                          const SizedBox(height: 24),
                          _Titulo('Principais motivos de desperdício'),
                          const SizedBox(height: 12),
                          if (resumo.motivos.isEmpty)
                            const _Vazio('Ainda não há desperdícios registados neste período.')
                          else
                            for (final motivo in resumo.motivos)
                              _LinhaResumo(
                                titulo: motivo.motivo,
                                subtitulo: '${motivo.ocorrencias} registo(s)',
                              ),
                          const SizedBox(height: 24),
                          _Titulo('Alimentos com desperdício'),
                          const SizedBox(height: 12),
                          if (resumo.produtos.isEmpty)
                            const _Vazio('Ainda não existem alimentos desperdiçados neste período.')
                          else
                            for (final produto in resumo.produtos)
                              _LinhaResumo(
                                titulo: produto.produto,
                                subtitulo:
                                    '${produto.ocorrencias} registo(s) · '
                                    '${EstatisticasFamilia.euros(produto.valorEstimado)} estimados',
                              ),
                          const SizedBox(height: 24),
                          _Titulo('Simulação de poupança'),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(17),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Se conseguíssemos reduzir o desperdício com preço conhecido:',
                                  style: TextStyle(color: _texto),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  '${(_reducao * 100).round()}% de redução',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: _texto,
                                  ),
                                ),
                                Slider(
                                  value: _reducao,
                                  min: 0.0,
                                  max: 1.0,
                                  divisions: 4,
                                  label: '${(_reducao * 100).round()}%',
                                  onChanged: (valor) =>
                                      setState(() => _reducao = valor),
                                ),
                                Text(
                                  EstatisticasFamilia.euros(
                                    resumo.simulacaoPoupanca(_reducao),
                                  ),
                                  style: const TextStyle(
                                    color: _primaria,
                                    fontSize: 26,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                const Text(
                                  'Valor hipotético que poderia ter sido evitado '
                                  'no mesmo período. Não representa poupança real.',
                                  style: TextStyle(
                                    color: _secundaria,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (resumo.totalMovimentos == 0) ...[
                            const SizedBox(height: 20),
                            const _Vazio(
                              'Ainda não há consumos ou desperdícios neste período. '
                              'Regista movimentos no inventário para veres os resultados.',
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
}

class _Titulo extends StatelessWidget {
  const _Titulo(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) => Text(
        texto,
        style: const TextStyle(
          color: Color(0xFF252A30),
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      );
}

class _Indicador extends StatelessWidget {
  const _Indicador({
    required this.icone,
    required this.titulo,
    required this.valor,
  });
  final IconData icone;
  final String titulo;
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
            Icon(icone, color: const Color(0xFF525B66)),
            const SizedBox(height: 11),
            Text(
              valor,
              style: const TextStyle(
                color: Color(0xFF252A30),
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              titulo,
              style: const TextStyle(
                color: Color(0xFF707781),
                fontSize: 12,
              ),
            ),
          ],
        ),
      );
}

class _GraficoMensal extends StatelessWidget {
  const _GraficoMensal({required this.serie});
  final List<EstatisticaMensal> serie;

  @override
  Widget build(BuildContext context) {
    var maximo = 1;
    for (final mes in serie) {
      if (mes.consumos > maximo) maximo = mes.consumos;
      if (mes.desperdicios > maximo) maximo = mes.desperdicios;
    }

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Wrap(
            spacing: 16,
            children: [
              _Legenda(cor: Color(0xFF525B66), texto: 'Consumos'),
              _Legenda(cor: Color(0xFFA8B0B8), texto: 'Desperdícios'),
            ],
          ),
          const SizedBox(height: 17),
          for (final mes in serie) ...[
            Row(
              children: [
                SizedBox(
                  width: 65,
                  child: Text(
                    mes.mes,
                    style: const TextStyle(
                      color: Color(0xFF707781),
                      fontSize: 11,
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    children: [
                      _Barra(
                        quantidade: mes.consumos,
                        maximo: maximo,
                        cor: const Color(0xFF525B66),
                      ),
                      const SizedBox(height: 4),
                      _Barra(
                        quantidade: mes.desperdicios,
                        maximo: maximo,
                        cor: const Color(0xFFA8B0B8),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 42,
                  child: Text(
                    '${mes.consumos} / ${mes.desperdicios}',
                    style: const TextStyle(fontSize: 10),
                    textAlign: TextAlign.right,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }
}

class _Legenda extends StatelessWidget {
  const _Legenda({required this.cor, required this.texto});
  final Color cor;
  final String texto;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: cor, borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(width: 5),
          Text(texto, style: const TextStyle(fontSize: 12)),
        ],
      );
}

class _Barra extends StatelessWidget {
  const _Barra({
    required this.quantidade,
    required this.maximo,
    required this.cor,
  });
  final int quantidade;
  final int maximo;
  final Color cor;

  @override
  Widget build(BuildContext context) => Container(
        height: 8,
        decoration: BoxDecoration(
          color: const Color(0xFFEEF0F2),
          borderRadius: BorderRadius.circular(5),
        ),
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: quantidade / maximo,
          child: Container(
            decoration: BoxDecoration(
              color: cor,
              borderRadius: BorderRadius.circular(5),
            ),
          ),
        ),
      );
}

class _LinhaResumo extends StatelessWidget {
  const _LinhaResumo({
    required this.titulo,
    required this.subtitulo,
  });
  final String titulo;
  final String subtitulo;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titulo,
              style: const TextStyle(
                color: Color(0xFF252A30),
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              subtitulo,
              style: const TextStyle(color: Color(0xFF707781), fontSize: 12),
            ),
          ],
        ),
      );
}

class _Vazio extends StatelessWidget {
  const _Vazio(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          texto,
          style: const TextStyle(color: Color(0xFF707781)),
        ),
      );
}
