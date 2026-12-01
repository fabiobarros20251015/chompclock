import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/family_service.dart';
import '../services/inventory_service.dart';
import 'common.dart';
import 'supabase_edit_food_screen.dart';
import 'supabase_inventory_history_screen.dart';
import 'supabase_movement_screen.dart';

/// Detalhe real de um lote, com operações autorizadas e histórico auditável.
class SupabaseFoodDetailScreen extends StatefulWidget {
  final FamiliaRemota familia;
  final ItemInventarioRemoto item;

  const SupabaseFoodDetailScreen({
    super.key, required this.familia, required this.item,
  });

  @override
  State<SupabaseFoodDetailScreen> createState() => _SupabaseFoodDetailScreenState();
}

class _SupabaseFoodDetailScreenState extends State<SupabaseFoodDetailScreen> {
  final InventoryService _service = InventoryService();
  ItemInventarioRemoto? _item;
  List<MovimentoInventarioRemoto> _historico = [];
  bool _aCarregar = true;
  String? _erro;

  bool get _podeEditar => widget.familia.papel == 'administrador' ||
      widget.familia.podeEditarInventario;

  @override
  void initState() {
    super.initState();
    _item = widget.item;
    _carregar();
  }

  Future<void> _carregar() async {
    if (!mounted) return;
    setState(() { _aCarregar = true; _erro = null; });
    try {
      final itens = await _service.listarInventario(widget.familia.id);
      final historico = await _service.listarHistorico(
        widget.familia.id, itemId: widget.item.id,
      );
      if (!mounted) return;
      ItemInventarioRemoto? atual;
      for (final item in itens) {
        if (item.id == widget.item.id) { atual = item; break; }
      }
      setState(() {
        _item = atual;
        _historico = historico;
      });
    } on PostgrestException catch (erro) {
      if (mounted) setState(() => _erro = erro.message);
    } catch (_) {
      if (mounted) setState(() =>
          _erro = 'Não foi possível atualizar o alimento.');
    } finally {
      if (mounted) setState(() => _aCarregar = false);
    }
  }

  Future<void> _registar(bool desperdicio) async {
    final atual = _item;
    if (atual == null) return;
    final guardado = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => SupabaseMovementScreen(
        familia: widget.familia,
        item: atual,
        desperdicio: desperdicio,
      )),
    );
    if (!mounted || guardado != true) return;
    await _carregar();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(
      desperdicio ? 'Desperdício registado.' : 'Consumo registado.',
    )));
  }

  Future<void> _editar() async {
    final atual = _item;
    if (atual == null) return;
    final guardado = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => SupabaseEditFoodScreen(
        familia: widget.familia, item: atual,
      )),
    );
    if (!mounted || guardado != true) return;
    await _carregar();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Detalhes do lote atualizados.'),
    ));
  }

  String _formatarQuantidade(ItemInventarioRemoto item) {
    final numero = item.quantidade.toStringAsFixed(3)
        .replaceAll(RegExp(r'0+$'), '')
        .replaceAll(RegExp(r'\.$'), '')
        .replaceAll('.', ',');
    return '$numero ${item.unidade == 'unidade' ? 'un.' : item.unidade}';
  }

  String _formatarValidade(DateTime? data) {
    if (data == null) return 'Não indicada';
    return '${data.day.toString().padLeft(2, '0')}/'
        '${data.month.toString().padLeft(2, '0')}/${data.year}';
  }

  @override
  Widget build(BuildContext context) {
    final atual = _item;
    return Scaffold(
      appBar: AppBar(title: const Text('Detalhe do alimento'), actions: [
        IconButton(
          tooltip: 'Atualizar',
          onPressed: _aCarregar ? null : _carregar,
          icon: const Icon(Icons.refresh),
        ),
      ]),
      body: SafeArea(child: ContentList(children: [
        SectionHeading(atual?.produto ?? widget.item.produto,
          subtitle: widget.familia.nome),
        if (_aCarregar)
          const Center(child: Padding(
            padding: EdgeInsets.all(24), child: CircularProgressIndicator(),
          ))
        else if (_erro != null) ...[
          InfoBox(_erro!, icon: Icons.error_outline),
          FilledButton(onPressed: _carregar, child: const Text('Tentar novamente')),
        ] else if (atual == null)
          const InfoBox('Este alimento já não está disponível na família.')
        else ...[
          SurfaceCard(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Quantidade disponível',
                style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 5),
              Text(_formatarQuantidade(atual),
                style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 16),
              Text('Categoria: ${atual.categoria}'),
              const SizedBox(height: 5),
              Text('Local: ${atual.local}'),
              const SizedBox(height: 5),
              Text('Validade: ${_formatarValidade(atual.validade)}'),
              if (atual.precoTotal != null) ...[
                const SizedBox(height: 5),
                Text('Preço original do lote: '
                  '${atual.precoTotal!.toStringAsFixed(2).replaceAll('.', ',')} €'),
              ],
            ],
          )),
          if (!_podeEditar)
            const InfoBox('Tens permissão de consulta. '
                'Só um membro autorizado pode modificar o inventário.'),
          if (_podeEditar && !atual.esgotado) ...[
            FilledButton.icon(
              onPressed: () => _registar(false),
              icon: const Icon(Icons.restaurant_outlined),
              label: const Text('Registar consumo'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => _registar(true),
              icon: const Icon(Icons.delete_outline),
              label: const Text('Registar desperdício'),
            ),
          ],
          if (_podeEditar) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _editar,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Editar local, validade e preço'),
            ),
          ],
          const SizedBox(height: 25),
          Row(children: [
            Expanded(child: Text('Movimentos recentes',
              style: Theme.of(context).textTheme.titleMedium)),
            TextButton(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(builder: (_) =>
                    SupabaseInventoryHistoryScreen(
                      familia: widget.familia,
                      itemId: widget.item.id,
                      nomeProduto: atual.produto,
                    )),
              ),
              child: const Text('Ver todos'),
            ),
          ]),
          const SizedBox(height: 12),
          if (_historico.isEmpty)
            const InfoBox('Ainda não há movimentos registados.')
          else
            for (final movimento in _historico.take(5))
              CartaoMovimentoRemoto(movimento: movimento),
        ],
      ])),
    );
  }
}
