import 'package:flutter/material.dart';
import '../app/app_scope.dart';
import '../core/formatters.dart';
import '../domain/models.dart';
import 'common.dart';
import 'inventory_screens.dart';

class AlertsScreen extends StatelessWidget {
  const AlertsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return FeaturePage(title: 'Alertas de validade', body: ContentList(children: [
      SectionHeading('Datas a acompanhar', subtitle: 'Avisar com ${app.alertDays} dias de antecedência'),
      const InfoBox('Os alertas são apresentados dentro da aplicação. '
        'Notificações com a aplicação fechada ainda não estão implementadas. '
        'Ultrapassar a data não remove o alimento automaticamente.'),
      if (app.alerts.isEmpty) const EmptyState('Sem alertas neste momento',
        'Não há lotes com stock dentro da antecedência escolhida.'),
      for (final alert in app.alerts) SurfaceCard(child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Expanded(child: Text(app.product(alert.item.produtoId).nome,
            style: Theme.of(context).textTheme.titleMedium)),
            StatusBadge(alert.lido ? 'LIDO' : 'NOVO')]),
          const SizedBox(height: 8), Text(alert.descricao),
          const SizedBox(height: 6),
          Text('${AppFormat.quantity(alert.item.quantidadeMilli)} '
            '${app.product(alert.item.produtoId).unidade.label} · ${app.locationName(alert.item.localId)}',
            style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            TextButton(onPressed: () => Navigator.push(context,
              MaterialPageRoute<void>(builder: (_) => LotDetailScreen(itemId: alert.item.id))),
              child: const Text('Ver alimento')),
            if (!alert.lido) TextButton(onPressed: app.saving ? null : () =>
              perform(context, () => app.markAlertRead(alert.item.id)), child: const Text('Marcar como lido')),
          ]),
        ])),
    ]));
  }
}

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}
class _HistoryScreenState extends State<HistoryScreen> {
  String type = 'todos';
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final rows = app.movements.where((m) => type == 'todos' || m.tipo.name == type).toList();
    final losses = app.movements.where((m) => m.tipo == TipoMovimento.desperdicio).toList();
    final unknown = losses.where((m) => m.custoEstimadoCentimos == null).length;
    return FeaturePage(title: 'Histórico alimentar', body: ContentList(children: [
      const SectionHeading('Consumo e desperdício', subtitle: 'Movimentos da família, mais recentes primeiro'),
      if (losses.isNotEmpty) ActionCard(title: 'Valor conhecido das perdas',
        subtitle: app.knownWasteCost == null ? 'Sem preços para calcular.'
          : '${AppFormat.money(app.knownWasteCost)}${unknown > 0 ? ' · $unknown perdas sem preço' : ''}'),
      const InfoBox('Os valores das perdas são estimativas com base no preço e '
        'na quantidade inicial de cada lote. Não representam poupança já obtida.'),
      ChoiceField<String>(label: 'Tipo de movimento', value: type,
        options: {'todos': 'Todos os movimentos', for (final t in TipoMovimento.values) t.name: t.label},
        onChanged: (v) => setState(() => type = v)),
      if (rows.isEmpty) const EmptyState('Ainda não há movimentos', 'Os registos aparecerão aqui.'),
      for (final m in rows) Builder(builder: (context) {
        final lot = app.findLot(m.itemId)!;
        final p = app.product(lot.produtoId);
        return SurfaceCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(p.nome, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 7),
          Text('${m.tipo.label} · ${AppFormat.quantity(m.quantidadeMilli)} ${p.unidade.label}'),
          if (m.motivoId != null) ...[
            const SizedBox(height: 5), Text(app.reasonName(m.motivoId), style: Theme.of(context).textTheme.bodySmall)],
          if (m.tipo == TipoMovimento.desperdicio && m.custoEstimadoCentimos != null) ...[
            const SizedBox(height: 5), Text('Custo estimado: ${AppFormat.money(m.custoEstimadoCentimos)}')],
          const SizedBox(height: 7),
          Text('${app.userById(m.utilizadorId).nome} · ${AppFormat.timestamp(m.registadoEm)}',
            style: Theme.of(context).textTheme.bodySmall),
        ]));
      }),
    ]));
  }
}
