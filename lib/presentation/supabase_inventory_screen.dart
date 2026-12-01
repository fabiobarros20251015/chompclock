import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../app/theme.dart';
import '../services/family_service.dart';
import '../services/inventory_service.dart';
import 'common.dart';
import 'supabase_add_food_screen.dart';
import 'supabase_food_detail_screen.dart';
import 'supabase_inventory_history_screen.dart';

/// Inventário da família, com dados persistidos no Supabase.
class SupabaseInventoryScreen extends StatefulWidget {
  final FamiliaRemota familia;

  const SupabaseInventoryScreen({super.key, required this.familia});

  @override
  State<SupabaseInventoryScreen> createState() => _SupabaseInventoryScreenState();
}

class _SupabaseInventoryScreenState extends State<SupabaseInventoryScreen> {
  final InventoryService _service = InventoryService();
  final TextEditingController _pesquisa = TextEditingController();

  List<ItemInventarioRemoto> _itens = [];
  bool _aCarregar = true;
  String? _erro;

  bool get _podeEditar => widget.familia.papel == 'administrador' ||
      widget.familia.podeEditarInventario;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void dispose() {
    _pesquisa.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    if (!mounted) return;
    setState(() {
      _aCarregar = true;
      _erro = null;
    });
    try {
      final itens = await _service.listarInventario(widget.familia.id);
      if (!mounted) return;
      setState(() {
        _itens = itens;
        _aCarregar = false;
      });
    } on PostgrestException catch (erro) {
      if (!mounted) return;
      setState(() {
        _erro = erro.message;
        _aCarregar = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _erro = 'Não foi possível consultar o inventário. Verifica a ligação.';
        _aCarregar = false;
      });
    }
  }

  Future<void> _adicionar() async {
    final guardado = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => SupabaseAddFoodScreen(familia: widget.familia),
      ),
    );
    if (!mounted || guardado != true) return;
    await _carregar();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Alimento adicionado ao inventário.'),
    ));
  }

  Future<void> _abrirDetalhe(ItemInventarioRemoto item) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => SupabaseFoodDetailScreen(
        familia: widget.familia, item: item,
      )),
    );
    // O stock pode ter mudado noutra página ou noutro telemóvel.
    if (!mounted) return;
    await _carregar();
  }

  Future<void> _abrirHistorico() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) =>
        SupabaseInventoryHistoryScreen(familia: widget.familia)),
    );
    if (!mounted) return;
    await _carregar();
  }

  String _quantidade(ItemInventarioRemoto item) {
    final valor = item.quantidade;
    final casas = valor == valor.truncateToDouble() ? 0 : 3;
    final fixo = valor.toStringAsFixed(casas);
    final numero = (casas == 0
            ? fixo
            : fixo.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), ''))
        .replaceAll('.', ',');
    // Para valores inteiros toStringAsFixed(0) não tem casas finais.
    final unidade = item.unidade == 'unidade'
        ? (valor == 1 ? 'unidade' : 'unidades')
        : item.unidade;
    return '$numero $unidade';
  }

  String _data(DateTime? data) {
    if (data == null) return 'Validade não indicada';
    return '${data.day.toString().padLeft(2, '0')}/'
        '${data.month.toString().padLeft(2, '0')}/'
        '${data.year}';
  }

  String? _estado(ItemInventarioRemoto item) {
    if (item.esgotado) return 'ESGOTADO';
    final dias = item.diasAteValidade();
    if (dias == null) return null;
    if (dias < 0) return 'PRAZO ULTRAPASSADO';
    if (dias == 0) return 'EXPIRA HOJE';
    if (dias <= 3) return 'A EXPIRAR';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final termo = _pesquisa.text.trim().toLowerCase();
    final visiveis = _itens.where((item) =>
        item.produto.toLowerCase().contains(termo) ||
        item.categoria.toLowerCase().contains(termo) ||
        item.local.toLowerCase().contains(termo)).toList();
    final ativos = _itens.where((item) => !item.esgotado).length;
    final urgentes = _itens.where((item) {
      if (item.esgotado) return false;
      final dias = item.diasAteValidade();
      return dias != null && dias <= 3;
    }).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Inventário'),
        actions: [
          IconButton(
            tooltip: 'Atualizar inventário',
            onPressed: _aCarregar ? null : _carregar,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: !_aCarregar && _erro == null && _podeEditar
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              onPressed: _adicionar,
              icon: const Icon(Icons.add),
              label: const Text('Adicionar alimento'),
            )
          : null,
      body: SafeArea(
        child: ContentList(children: [
          SectionHeading('Alimentos de ${widget.familia.nome}',
            subtitle: 'Inventário partilhado da família'),
          if (_aCarregar) ...[
            const SizedBox(height: 44),
            const Center(child: CircularProgressIndicator()),
          ] else if (_erro != null) ...[
            InfoBox(_erro!, icon: Icons.error_outline),
            FilledButton(
              onPressed: _carregar,
              child: const Text('Tentar novamente'),
            ),
          ] else ...[
            SurfaceCard(child: Row(children: [
              Expanded(child: _ResumoValor(
                valor: '$ativos', legenda: 'Lotes com stock',
              )),
              const SizedBox(width: 12),
              Expanded(child: _ResumoValor(
                valor: '$urgentes', legenda: 'A expirar / expirados',
              )),
            ])),
            if (!_podeEditar)
              const InfoBox('Tens permissão para consultar esta família. '
                  'Apenas membros autorizados podem alterar o inventário.'),
            OutlinedButton.icon(
              onPressed: _abrirHistorico,
              icon: const Icon(Icons.history),
              label: const Text('Ver histórico da família'),
            ),
            const SizedBox(height: 18),
            if (_itens.isEmpty)
              const EmptyState('Inventário vazio',
                  'Adiciona o primeiro alimento para começares o inventário.'),
            if (_itens.isNotEmpty) ...[
              TextField(
                controller: _pesquisa,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Pesquisar alimentos',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
              const SizedBox(height: 20),
              if (visiveis.isEmpty)
                const EmptyState('Sem resultados',
                    'Experimenta outro nome, categoria ou local.'),
              for (final item in visiveis)
                SurfaceCard(onTap: () => _abrirDetalhe(item), child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(child: Text(item.produto,
                        style: Theme.of(context).textTheme.titleMedium)),
                      if (_estado(item) != null)
                        Flexible(child: StatusBadge(_estado(item)!)),
                    ]),
                    const SizedBox(height: 7),
                    Text('${_quantidade(item)} · ${item.local}',
                      style: Theme.of(context).textTheme.bodyMedium),
                    const SizedBox(height: 5),
                    Text('${item.categoria} · ${_data(item.validade)}',
                      style: Theme.of(context).textTheme.bodySmall),
                    if (item.precoTotal != null) ...[
                      const SizedBox(height: 5),
                      Text('Preço do lote: '
                          '${item.precoTotal!.toStringAsFixed(2).replaceAll('.', ',')} €',
                        style: Theme.of(context).textTheme.bodySmall),
                    ],
                    const SizedBox(height: 10),
                    Text('Abrir detalhe e movimentos  ›',
                      style: Theme.of(context).textTheme.bodySmall),
                  ],
                )),
            ],
            const SizedBox(height: 90),
          ],
        ]),
      ),
    );
  }
}

class _ResumoValor extends StatelessWidget {
  final String valor;
  final String legenda;

  const _ResumoValor({required this.valor, required this.legenda});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(valor, style: Theme.of(context).textTheme.headlineMedium),
      const SizedBox(height: 5),
      Text(legenda, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}
