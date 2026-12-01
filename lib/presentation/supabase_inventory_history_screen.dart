import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/family_service.dart';
import '../services/inventory_service.dart';
import 'common.dart';

/// Histórico real de movimentos: entradas, consumo, desperdício e ajustes.
class SupabaseInventoryHistoryScreen extends StatefulWidget {
  final FamiliaRemota familia;
  final int? itemId;
  final String? nomeProduto;

  const SupabaseInventoryHistoryScreen({
    super.key,
    required this.familia,
    this.itemId,
    this.nomeProduto,
  });

  @override
  State<SupabaseInventoryHistoryScreen> createState() =>
      _SupabaseInventoryHistoryScreenState();
}

class _SupabaseInventoryHistoryScreenState
    extends State<SupabaseInventoryHistoryScreen> {
  final InventoryService _service = InventoryService();
  List<MovimentoInventarioRemoto> _movimentos = [];
  bool _aCarregar = true;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() { _aCarregar = true; _erro = null; });
    try {
      final movimentos = await _service.listarHistorico(
        widget.familia.id, itemId: widget.itemId,
      );
      if (!mounted) return;
      setState(() => _movimentos = movimentos);
    } on PostgrestException catch (erro) {
      if (mounted) setState(() => _erro = erro.message);
    } catch (_) {
      if (mounted) setState(() =>
          _erro = 'Não foi possível carregar o histórico.');
    } finally {
      if (mounted) setState(() => _aCarregar = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Histórico do inventário'), actions: [
      IconButton(
        tooltip: 'Atualizar histórico',
        onPressed: _aCarregar ? null : _carregar,
        icon: const Icon(Icons.refresh),
      ),
    ]),
    body: SafeArea(child: ContentList(children: [
      SectionHeading(widget.nomeProduto ?? 'Movimentos da família',
        subtitle: widget.familia.nome),
      const InfoBox('Mostram-se os 100 movimentos mais recentes. '
          'Cada movimento identifica a operação, a quantidade e o autor.'),
      if (_aCarregar) ...[
        const SizedBox(height: 32),
        const Center(child: CircularProgressIndicator()),
      ] else if (_erro != null) ...[
        InfoBox(_erro!, icon: Icons.error_outline),
        FilledButton(onPressed: _carregar, child: const Text('Tentar novamente')),
      ] else if (_movimentos.isEmpty)
        const EmptyState('Sem movimentos',
          'As entradas, consumos e desperdícios surgem aqui após serem registados.')
      else
        for (final movimento in _movimentos)
          CartaoMovimentoRemoto(movimento: movimento),
    ])),
  );
}

/// Cartão reutilizável de um movimento real guardado no Supabase.
class CartaoMovimentoRemoto extends StatelessWidget {
  final MovimentoInventarioRemoto movimento;
  const CartaoMovimentoRemoto({super.key, required this.movimento});

  String get _titulo {
    switch (movimento.tipo) {
      case 'entrada': return 'Entrada';
      case 'consumo': return 'Consumo';
      case 'desperdicio': return 'Desperdício';
      case 'ajuste': return 'Ajuste';
      default: return movimento.tipo;
    }
  }

  String get _data {
    final d = movimento.registadoEm.toLocal();
    return '${d.day.toString().padLeft(2, '0')}/'
        '${d.month.toString().padLeft(2, '0')}/${d.year} '
        '${d.hour.toString().padLeft(2, '0')}:'
        '${d.minute.toString().padLeft(2, '0')}';
  }

  String get _quantidade {
    final valor = movimento.quantidade;
    final texto = valor.toStringAsFixed(3)
        .replaceAll(RegExp(r'0+$'), '')
        .replaceAll(RegExp(r'\.$'), '')
        .replaceAll('.', ',');
    return '$texto ${movimento.unidade == 'unidade' ? 'un.' : movimento.unidade}';
  }

  @override
  Widget build(BuildContext context) => SurfaceCard(child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(children: [
        Expanded(child: Text(movimento.produto,
          style: Theme.of(context).textTheme.titleMedium)),
        StatusBadge(_titulo.toUpperCase()),
      ]),
      const SizedBox(height: 8),
      Text('$_quantidade · $_data',
        style: Theme.of(context).textTheme.bodyMedium),
      const SizedBox(height: 5),
      Text('Por ${movimento.utilizador}',
        style: Theme.of(context).textTheme.bodySmall),
      if (movimento.motivo != null) ...[
        const SizedBox(height: 5),
        Text('Motivo: ${movimento.motivo}',
          style: Theme.of(context).textTheme.bodySmall),
      ],
    ],
  ));
}
