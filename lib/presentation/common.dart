import 'package:flutter/material.dart';
import '../app/theme.dart';
import '../domain/models.dart';

class SectionHeading extends StatelessWidget {
  final String title;
  final String? subtitle;
  const SectionHeading(this.title, {super.key, this.subtitle});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: Theme.of(context).textTheme.titleLarge),
      if (subtitle != null) ...[
        const SizedBox(height: 7),
        Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
      ],
    ]),
  );
}

class ContentList extends StatelessWidget {
  final List<Widget> children;
  const ContentList({super.key, required this.children});
  @override
  Widget build(BuildContext context) => Align(alignment: Alignment.topCenter,
    child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 680),
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: children)));
}

class FeaturePage extends StatelessWidget {
  final String title;
  final Widget body;
  final List<Widget>? actions;
  const FeaturePage({super.key, required this.title, required this.body, this.actions});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(title), actions: actions),
    body: SafeArea(top: false, child: body));
}

class SurfaceCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  const SurfaceCard({super.key, required this.child, this.onTap,
    this.padding = const EdgeInsets.all(16)});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Material(color: Colors.white, borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child))),
  );
}

class ActionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final String? badge;
  const ActionCard({super.key, required this.title, required this.subtitle,
    this.onTap, this.badge});
  @override
  Widget build(BuildContext context) => SurfaceCard(onTap: onTap,
    child: Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
      children: [Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8), Text(subtitle, style: Theme.of(context).textTheme.bodySmall)])),
      if (badge != null) ...[const SizedBox(width: 8), StatusBadge(badge!)],
      if (onTap != null) const Padding(padding: EdgeInsets.only(left: 8),
        child: Icon(Icons.chevron_right, color: AppColors.muted, size: 20)),
    ]));
}

class StatusBadge extends StatelessWidget {
  final String label;
  const StatusBadge(this.label, {super.key});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(color: AppColors.soft, borderRadius: BorderRadius.circular(7)),
    child: Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700,
      color: AppColors.primary)));
}

class InfoBox extends StatelessWidget {
  final String text;
  final IconData icon;
  const InfoBox(this.text, {super.key, this.icon = Icons.info_outline});
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 16), padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: AppColors.soft, borderRadius: BorderRadius.circular(12)),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, size: 19, color: AppColors.primary), const SizedBox(width: 10),
      Expanded(child: Text(text, style: Theme.of(context).textTheme.bodySmall)),
    ]));
}

class EmptyState extends StatelessWidget {
  final String title;
  final String text;
  const EmptyState(this.title, this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.symmetric(vertical: 35),
    child: Column(children: [const Icon(Icons.inventory_2_outlined, size: 38, color: AppColors.muted),
      const SizedBox(height: 16), Text(title, textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8), Text(text, textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall)]));
}

class ChoiceField<T> extends StatelessWidget {
  final String label;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T>? onChanged;
  const ChoiceField({super.key, required this.label, required this.value,
    required this.options, required this.onChanged});
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(bottom: 16),
    child: InputDecorator(decoration: InputDecoration(labelText: label, enabled: onChanged != null),
      child: DropdownButtonHideUnderline(child: DropdownButton<T>(
        isExpanded: true, isDense: true, value: value,
        items: options.entries.map((e) => DropdownMenuItem<T>(value: e.key,
          child: Text(e.value, overflow: TextOverflow.ellipsis))).toList(),
        onChanged: onChanged == null ? null : (v) { if (v != null) onChanged!(v); },
      ))));
}

Future<bool> perform(BuildContext context, Future<void> Function() operation, {String? success}) async {
  try {
    await operation();
    if (context.mounted && success != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(success)));
    }
    return true;
  } on DomainException catch (e) {
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Não foi possível guardar. A alteração não foi aplicada.')));
    }
  }
  return false;
}

Future<bool> askConfirmation(BuildContext context, String title, String message,
    {String confirmLabel = 'Confirmar'}) async => await showDialog<bool>(context: context,
      builder: (c) => AlertDialog(title: Text(title), content: Text(message), actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(confirmLabel)),
      ])) ?? false;

Future<String?> askText(BuildContext context, String title, String label) async {
  final controller = TextEditingController();
  final answer = await showDialog<String>(context: context, builder: (c) => AlertDialog(
    title: Text(title), content: TextField(controller: controller, autofocus: true,
      maxLength: 100, decoration: InputDecoration(labelText: label)), actions: [
      TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancelar')),
      FilledButton(onPressed: () => Navigator.pop(c, controller.text.trim()), child: const Text('Guardar')),
    ]));
  // O diálogo termina a animação antes de o controlador ser descartado.
  await Future<void>.delayed(const Duration(milliseconds: 250));
  controller.dispose();
  return answer;
}
