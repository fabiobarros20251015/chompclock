import 'package:flutter/material.dart';
import '../app/app_scope.dart';
import '../core/formatters.dart';
import '../domain/models.dart';
import 'common.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});
  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}
class _InventoryScreenState extends State<InventoryScreen> {
  String search = '';
  int location = 0;
  int category = 0;
  bool showEmpty = false;
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final availableLocations = {0: 'Todos os locais', for (final l in app.locations) l.id: l.nome};
    final validLocation = availableLocations.containsKey(location) ? location : 0;
    final items = app.lots.where((i) {
      final p = app.product(i.produtoId);
      return (showEmpty || i.quantidadeMilli > 0) &&
        (validLocation == 0 || i.localId == validLocation) &&
        (category == 0 || p.categoriaId == category) &&
        p.nome.toLowerCase().contains(search.trim().toLowerCase());
    }).toList();
    items.sort((a, b) {
      if (a.validade == null) return b.validade == null ? a.id.compareTo(b.id) : 1;
      if (b.validade == null) return -1;
      return a.validade!.compareTo(b.validade!);
    });
    return ContentList(children: [
      SectionHeading('Inventário alimentar', subtitle: '${app.family!.nome} · ${items.length} lotes'),
      if (!app.canEdit) const InfoBox('Apenas consulta. O administrador pode autorizar a edição.', icon: Icons.lock_outline),
      TextField(decoration: const InputDecoration(labelText: 'Pesquisar alimento',
        prefixIcon: Icon(Icons.search)), onChanged: (v) => setState(() => search = v)),
      const SizedBox(height: 16),
      ChoiceField<int>(label: 'Local', value: validLocation, options: availableLocations,
        onChanged: (v) => setState(() => location = v)),
      ChoiceField<int>(label: 'Categoria', value: category,
        options: {0: 'Todas as categorias', for (final c in app.categories) c.id: c.nome},
        onChanged: (v) => setState(() => category = v)),
      SwitchListTile.adaptive(contentPadding: EdgeInsets.zero,
        title: const Text('Mostrar lotes sem stock'), value: showEmpty,
        onChanged: (v) => setState(() => showEmpty = v)),
      const SizedBox(height: 12),
      if (items.isEmpty) const EmptyState('Nenhum alimento encontrado',
        'Experimenta outros filtros ou adiciona um alimento.'),
      for (final i in items) LotCard(item: i),
      const SizedBox(height: 12),
      FilledButton.icon(onPressed: !app.canEdit || app.saving ? null : () =>
        Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const LotFormScreen())),
        icon: const Icon(Icons.add), label: const Text('Adicionar alimento')),
    ]);
  }
}

class LotCard extends StatelessWidget {
  final ItemInventario item;
  const LotCard({super.key, required this.item});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = app.product(item.produtoId);
    final days = item.validade == null ? null : app.validadeService.diasAte(item.validade!, app.clock());
    final String? badge = item.quantidadeMilli == 0 ? 'SEM STOCK' : days == null ? null
      : days < 0 ? 'ULTRAPASSADA' : days == 0 ? 'HOJE' : days <= app.alertDays ? '$days DIA(S)' : null;
    return ActionCard(title: p.nome,
      subtitle: '${AppFormat.quantity(item.quantidadeMilli)} ${p.unidade.label} · '
        '${app.locationName(item.localId)}\n${AppFormat.date(item.validade)}',
      badge: badge, onTap: () => Navigator.push(context,
        MaterialPageRoute<void>(builder: (_) => LotDetailScreen(itemId: item.id))));
  }
}

class LotDetailScreen extends StatelessWidget {
  final int itemId;
  const LotDetailScreen({super.key, required this.itemId});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final item = app.findLot(itemId);
    if (item == null) return const FeaturePage(title: 'Alimento',
      body: Center(child: Text('Este registo já não está disponível.')));
    final p = app.product(item.produtoId);
    final hasOutflow = app.hasOutflow(itemId);
    return FeaturePage(title: 'Detalhe do alimento', body: ContentList(children: [
      SectionHeading(p.nome, subtitle: 'Lote #${item.id} · ${app.categoryName(p.categoriaId)}'),
      ActionCard(title: 'Quantidade disponível', subtitle: '${AppFormat.quantity(item.quantidadeMilli)} ${p.unidade.label}'),
      ActionCard(title: 'Local de armazenamento', subtitle: app.locationName(item.localId)),
      ActionCard(title: 'Data de validade indicada', subtitle: AppFormat.date(item.validade)),
      ActionCard(title: 'Preço do lote na entrada', subtitle: AppFormat.money(item.precoTotalCentimos)),
      ActionCard(title: 'Registado por ${app.userById(item.registadoPor).nome}',
        subtitle: AppFormat.timestamp(item.criadoEm)),
      if (!app.canEdit) const InfoBox('Este perfil tem acesso de consulta.'),
      FilledButton(onPressed: !app.canEdit || app.saving || item.quantidadeMilli == 0 ? null : () =>
        Navigator.push(context, MaterialPageRoute<void>(builder: (_) => MovementScreen(
          itemId: item.id, type: TipoMovimento.consumo))), child: const Text('Registar consumo')),
      const SizedBox(height: 12),
      OutlinedButton(onPressed: !app.canEdit || app.saving || item.quantidadeMilli == 0 ? null : () =>
        Navigator.push(context, MaterialPageRoute<void>(builder: (_) => MovementScreen(
          itemId: item.id, type: TipoMovimento.desperdicio))), child: const Text('Registar desperdício')),
      const SizedBox(height: 12),
      TextButton(onPressed: !app.canEdit || app.saving ? null : () => Navigator.push(context,
        MaterialPageRoute<void>(builder: (_) => LotFormScreen(itemId: item.id))),
        child: const Text('Editar local, validade e preço')),
      if (!hasOutflow && app.canEdit) TextButton(onPressed: app.saving ? null : () async {
        final confirmed = await askConfirmation(context, 'Eliminar registo por engano?',
          'O lote e a sua entrada serão eliminados. Isto não regista desperdício. '
          'Só é permitido antes de qualquer consumo ou desperdício.', confirmLabel: 'Eliminar registo');
        if (!confirmed || !context.mounted) return;
        final ok = await perform(context, () => app.removeUnchangedLot(item.id));
        if (ok && context.mounted) Navigator.pop(context);
      }, child: const Text('Eliminar registo por engano')),
    ]));
  }
}

class LotFormScreen extends StatefulWidget {
  final int? itemId;
  const LotFormScreen({super.key, this.itemId});
  @override
  State<LotFormScreen> createState() => _LotFormScreenState();
}
class _LotFormScreenState extends State<LotFormScreen> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final quantity = TextEditingController();
  final price = TextEditingController();
  int category = 1;
  int? location;
  UnidadeMedida unit = UnidadeMedida.unidade;
  DateTime? expiry;
  bool loaded = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (loaded) return;
    final app = AppScope.of(context);
    location = app.locations.isEmpty ? null : app.locations.first.id;
    if (widget.itemId != null) {
      final item = app.findLot(widget.itemId!);
      if (item != null) {
        final p = app.product(item.produtoId);
        name.text = p.nome; category = p.categoriaId; unit = p.unidade;
        quantity.text = AppFormat.quantity(item.quantidadeInicialMilli);
        price.text = AppFormat.moneyInput(item.precoTotalCentimos);
        expiry = item.validade; location = item.localId;
      }
    }
    loaded = true;
  }
  @override
  void dispose() { name.dispose(); quantity.dispose(); price.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final editing = widget.itemId != null;
    final priceLocked = editing && app.hasOutflow(widget.itemId!);
    return FeaturePage(title: editing ? 'Editar alimento' : 'Adicionar alimento', body: Form(key: form,
      child: ContentList(children: [
        SectionHeading(editing ? 'Corrigir os dados do lote' : 'Regista o que compraste',
          subtitle: 'Cada compra com validade diferente fica num lote separado.'),
        if (editing) const InfoBox('A quantidade inicial não é editável. '
          'Regista as saídas através de consumo ou desperdício.'),
        TextFormField(controller: name, enabled: !editing && !app.saving,
          maxLength: 150, decoration: const InputDecoration(labelText: 'Alimento'),
          validator: (v) => v == null || v.trim().isEmpty ? 'Indica o alimento.' : null),
        const SizedBox(height: 12),
        ChoiceField<int>(label: 'Categoria', value: category,
          options: {for (final c in app.categories) c.id: c.nome},
          onChanged: editing || app.saving ? null : (v) => setState(() => category = v)),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: TextFormField(controller: quantity, enabled: !editing && !app.saving,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Quantidade'),
            validator: (v) => (AppFormat.parseFixed(v ?? '') ?? 0) <= 0
              ? 'Usa até 3 casas decimais.' : null)),
          const SizedBox(width: 12),
          Expanded(child: ChoiceField<UnidadeMedida>(label: 'Unidade', value: unit,
            options: {for (final u in UnidadeMedida.values) u: u.label},
            onChanged: editing || app.saving ? null : (v) => setState(() => unit = v))),
        ]),
        const SizedBox(height: 4),
        if (location != null) ChoiceField<int>(label: 'Local de armazenamento', value: location!,
          options: {for (final l in app.locations) l.id: l.nome},
          onChanged: app.saving ? null : (v) => setState(() => location = v)),
        SurfaceCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Validade (opcional)', style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 7), Text(AppFormat.date(expiry)),
          Wrap(spacing: 8, children: [
            TextButton.icon(icon: const Icon(Icons.calendar_today_outlined, size: 18),
              onPressed: app.saving ? null : () async {
                final now = DateTime.now();
                final picked = await showDatePicker(context: context,
                  initialDate: expiry ?? now, firstDate: DateTime(2000), lastDate: DateTime(2100));
                if (picked != null && mounted) setState(() => expiry = picked);
              }, label: const Text('Selecionar data')),
            if (expiry != null) TextButton(onPressed: app.saving ? null : () => setState(() => expiry = null),
              child: const Text('Sem data')),
          ]),
        ])),
        TextFormField(controller: price, enabled: !priceLocked && !app.saving,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: 'Preço total do lote (opcional)', suffixText: '€',
            helperText: priceLocked ? 'Fixado após o primeiro consumo ou desperdício.' : 'Preço da quantidade total, não por unidade.'),
          validator: (v) => v != null && v.trim().isNotEmpty && AppFormat.parseFixed(v, places: 2) == null
            ? 'Indica um preço válido, por exemplo 3,60.' : null),
        const SizedBox(height: 24),
        FilledButton(onPressed: !app.canEdit || app.saving ? null : () async {
          if (!form.currentState!.validate() || location == null) return;
          final cents = price.text.trim().isEmpty ? null : AppFormat.parseFixed(price.text, places: 2);
          final ok = await perform(context, () => editing
            ? app.editLot(widget.itemId!, location: location!, expiry: expiry, price: cents)
            : app.addLot(name: name.text, category: category, unit: unit, location: location!,
                quantity: AppFormat.parseFixed(quantity.text)!, expiry: expiry, price: cents),
            success: editing ? 'Dados atualizados.' : 'Alimento guardado no inventário.');
          if (ok && context.mounted) Navigator.pop(context);
        }, child: Text(app.saving ? 'A guardar...' : editing ? 'Guardar alterações' : 'Guardar alimento')),
      ])));
  }
}

class MovementScreen extends StatefulWidget {
  final int itemId;
  final TipoMovimento type;
  const MovementScreen({super.key, required this.itemId, required this.type});
  @override
  State<MovementScreen> createState() => _MovementScreenState();
}
class _MovementScreenState extends State<MovementScreen> {
  final form = GlobalKey<FormState>();
  final quantity = TextEditingController();
  int reason = 0;
  @override
  void dispose() { quantity.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final lot = app.findLot(widget.itemId);
    if (lot == null) return const FeaturePage(title: 'Movimento', body: Center(child: Text('Lote indisponível.')));
    final p = app.product(lot.produtoId);
    final waste = widget.type == TipoMovimento.desperdicio;
    final amount = AppFormat.parseFixed(quantity.text);
    return FeaturePage(title: waste ? 'Registar desperdício' : 'Registar consumo',
      body: Form(key: form, child: ContentList(children: [
        SectionHeading(p.nome, subtitle: 'Lote #${lot.id}'),
        ActionCard(title: 'Disponível', subtitle: '${AppFormat.quantity(lot.quantidadeMilli)} ${p.unidade.label}'),
        TextFormField(controller: quantity, enabled: !app.saving,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: waste ? 'Quantidade desperdiçada' : 'Quantidade consumida', suffixText: p.unidade.label),
          onChanged: (_) => setState(() {}), validator: (value) {
            final n = AppFormat.parseFixed(value ?? '');
            if (n == null || n <= 0) return 'Indica uma quantidade positiva, com até 3 casas decimais.';
            if (n > lot.quantidadeMilli) return 'A quantidade é superior ao stock disponível.';
            return null;
          }),
        const SizedBox(height: 20),
        if (waste) ChoiceField<int>(label: 'Motivo obrigatório', value: reason,
          options: {0: 'Selecionar motivo', for (final r in app.reasons) r.id: r.descricao},
          onChanged: app.saving ? null : (v) => setState(() => reason = v)),
        if (amount != null && amount > 0 && amount <= lot.quantidadeMilli) ...[
          InfoBox('Depois do registo: ${AppFormat.quantity(lot.quantidadeMilli - amount)} ${p.unidade.label}.'),
          if (waste && lot.precoTotalCentimos != null)
            InfoBox('Custo estimado desta perda: ${AppFormat.money(lot.custoEstimado(amount))}.'),
        ],
        Text('O movimento fica associado a ${app.user!.nome}, com a data e hora atuais.',
          style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 28),
        FilledButton(onPressed: !app.canEdit || app.saving ? null : () async {
          if (!form.currentState!.validate()) return;
          if (waste && reason == 0) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Seleciona o motivo do desperdício.')));
            return;
          }
          final ok = await perform(context, () => app.recordMovement(lot.id, widget.type,
            AppFormat.parseFixed(quantity.text)!, reasonId: waste ? reason : null),
            success: waste ? 'Desperdício registado.' : 'Consumo registado.');
          if (ok && context.mounted) Navigator.pop(context);
        }, child: Text(app.saving ? 'A guardar...' : 'Confirmar ${waste ? 'desperdício' : 'consumo'}')),
      ])));
  }
}
