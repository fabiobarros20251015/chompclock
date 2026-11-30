import 'package:flutter/material.dart';
import '../app/app_scope.dart';
import 'common.dart';
import 'inventory_screens.dart';
import 'alerts_history_screens.dart';

class HomeScreen extends StatelessWidget {
  final VoidCallback openInventory;
  final VoidCallback openShopping;
  const HomeScreen({super.key, required this.openInventory, required this.openShopping});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final available = app.lots.where((i) => i.quantidadeMilli > 0).length;
    final alertCount = app.alerts.length;
    return ContentList(children: [
      SectionHeading('O que há em casa?', subtitle: '${app.family!.nome} · Olá, ${app.user!.nome}'),
      if (!app.canEdit) const InfoBox('Perfil de consulta. Podes explorar os dados, mas não alterá-los.',
        icon: Icons.lock_outline),
      ActionCard(title: '$available lotes disponíveis',
        subtitle: 'Frigorífico, congelador, despensa e armários', onTap: openInventory),
      ActionCard(title: '$alertCount datas a acompanhar',
        subtitle: 'Lotes próximos da validade ou com a data ultrapassada',
        badge: alertCount == 0 ? null : 'ALERTA',
        onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const AlertsScreen()))),
      ActionCard(title: 'Lista de compras', subtitle: '${app.pendingPurchases} produtos por comprar',
        onTap: openShopping),
      ActionCard(title: 'Consumo e desperdício', subtitle: 'Consulta os movimentos e as perdas registadas',
        onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const HistoryScreen()))),
      const SizedBox(height: 24),
      FilledButton(onPressed: !app.canEdit || app.saving ? null : () => Navigator.push(context,
        MaterialPageRoute<void>(builder: (_) => const LotFormScreen())), child: const Text('Adicionar alimento')),
      const SizedBox(height: 18),
      Text('Inventário de demonstração local · Sem sincronização com o Supabase', style: Theme.of(context).textTheme.bodySmall),
    ]);
  }
}
