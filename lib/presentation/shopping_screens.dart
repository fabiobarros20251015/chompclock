import 'package:flutter/material.dart';
import '../app/app_scope.dart';
import '../core/formatters.dart';
import '../domain/models.dart';
import 'common.dart';

class ShoppingScreen extends StatefulWidget {
  const ShoppingScreen({super.key});
  @override
  State<ShoppingScreen> createState() => _ShoppingScreenState();
}
class _ShoppingScreenState extends State<ShoppingScreen> {
  int? listId;
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final lists = app.shoppingLists;
    final selected = lists.isEmpty ? null : lists.any((l) => l.id == listId) ? listId : lists.first.id;
    final items = app.shoppingItems.where((i) => i.listaId == selected).toList()
      ..sort((a, b) => (a.comprado ? 1 : 0).compareTo(b.comprado ? 1 : 0));
    return ContentList(children: [
      SectionHeading('Lista de compras', subtitle: '${app.family!.nome} · ${items.where((i) => !i.comprado).length} por comprar'),
      const InfoBox('Marcar como comprado não adiciona o alimento ao inventário. '
        'Regista a compra no inventário com o local e a validade correspondentes.'),
      if (!app.canEdit) const InfoBox('Este perfil só pode consultar a lista.', icon: Icons.lock_outline),
      if (selected != null) ChoiceField<int>(label: 'Lista', value: selected,
        options: {for (final l in lists) l.id: l.titulo},
        onChanged: (v) => setState(() => listId = v)),
      if (items.isEmpty) const EmptyState('A lista está vazia', 'Adiciona os alimentos que precisas de comprar.'),
      for (final row in items) SurfaceCard(child: Row(children: [
        Checkbox(value: row.comprado, semanticLabel: 'Marcar ${app.product(row.produtoId).nome} como comprado',
          onChanged: !app.canEdit || app.saving ? null : (v) => perform(context, () => app.markBought(row.id, v ?? false))),
        const SizedBox(width: 6),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(app.product(row.produtoId).nome, style: TextStyle(fontWeight: FontWeight.w700,
            decoration: row.comprado ? TextDecoration.lineThrough : null)),
          const SizedBox(height: 4),
          Text('${AppFormat.quantity(row.quantidadeMilli)} ${app.product(row.produtoId).unidade.label}',
            style: Theme.of(context).textTheme.bodySmall),
        ])),
        if (app.canEdit) IconButton(tooltip: 'Remover da lista', icon: const Icon(Icons.close, size: 20),
          onPressed: app.saving ? null : () async {
            final confirmed = await askConfirmation(context, 'Remover produto?',
              'O produto será retirado apenas desta lista de compras.', confirmLabel: 'Remover');
            if (confirmed && context.mounted) await perform(context, () => app.removeShoppingItem(row.id));
          }),
      ])),
      const SizedBox(height: 12),
      FilledButton.icon(onPressed: !app.canEdit || app.saving || selected == null ? null : () =>
        Navigator.push(context, MaterialPageRoute<void>(builder: (_) => ShoppingItemForm(listId: selected))),
        icon: const Icon(Icons.add), label: const Text('Adicionar produto')),
      const SizedBox(height: 8),
      TextButton(onPressed: !app.canEdit || app.saving ? null : () async {
        final name = await askText(context, 'Nova lista', 'Título');
        if (name == null || !context.mounted) return;
        final ok = await perform(context, () => app.createShoppingList(name));
        if (ok && mounted) setState(() => listId = app.shoppingLists.last.id);
      }, child: const Text('Criar outra lista')),
    ]);
  }
}

class ShoppingItemForm extends StatefulWidget {
  final int listId;
  const ShoppingItemForm({super.key, required this.listId});
  @override
  State<ShoppingItemForm> createState() => _ShoppingItemFormState();
}
class _ShoppingItemFormState extends State<ShoppingItemForm> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final quantity = TextEditingController(text: '1');
  int category = 6;
  UnidadeMedida unit = UnidadeMedida.unidade;
  @override
  void dispose() { name.dispose(); quantity.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return FeaturePage(title: 'Adicionar à lista', body: Form(key: form, child: ContentList(children: [
      const SectionHeading('O que falta comprar?'),
      TextFormField(controller: name, maxLength: 150,
        decoration: const InputDecoration(labelText: 'Alimento'),
        validator: (v) => v == null || v.trim().isEmpty ? 'Indica o alimento.' : null),
      const SizedBox(height: 12),
      ChoiceField<int>(label: 'Categoria', value: category,
        options: {for (final c in app.categories) c.id: c.nome},
        onChanged: app.saving ? null : (v) => setState(() => category = v)),
      ChoiceField<UnidadeMedida>(label: 'Unidade', value: unit,
        options: {for (final u in UnidadeMedida.values) u: u.label},
        onChanged: app.saving ? null : (v) => setState(() => unit = v)),
      TextFormField(controller: quantity,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: const InputDecoration(labelText: 'Quantidade'),
        validator: (v) => (AppFormat.parseFixed(v ?? '') ?? 0) <= 0 ? 'Indica uma quantidade positiva.' : null),
      const SizedBox(height: 24),
      FilledButton(onPressed: !app.canEdit || app.saving ? null : () async {
        if (!form.currentState!.validate()) return;
        final ok = await perform(context, () => app.addShoppingItem(listId: widget.listId,
          name: name.text, category: category, unit: unit, quantity: AppFormat.parseFixed(quantity.text)!),
          success: 'Produto adicionado à lista.');
        if (ok && context.mounted) Navigator.pop(context);
      }, child: Text(app.saving ? 'A guardar...' : 'Adicionar produto')),
    ])));
  }
}
