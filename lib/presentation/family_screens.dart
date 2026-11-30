import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app/app_scope.dart';
import '../core/formatters.dart';
import 'common.dart';

class FamilyScreen extends StatelessWidget {
  const FamilyScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return FeaturePage(title: 'Família e permissões', body: ContentList(children: [
      SectionHeading(app.family?.nome ?? 'Família', subtitle: 'Partilha local de demonstração'),
      const InfoBox('Cada perfil tem permissões próprias. Nesta versão, a troca entre '
        'perfis acontece no mesmo dispositivo, sem sincronização remota.'),
      for (final m in app.members) SurfaceCard(child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(app.userById(m.utilizadorId).nome, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 5),
          Text(m.administrador ? 'Administrador' : m.podeEditar ? 'Membro com edição' : 'Membro de consulta',
            style: Theme.of(context).textTheme.bodySmall),
          if (!m.administrador) SwitchListTile.adaptive(contentPadding: EdgeInsets.zero,
            title: const Text('Permitir edição'),
            subtitle: const Text('Inventário, consumo, desperdício e compras'),
            value: m.permiteEdicao, onChanged: !app.isAdmin || app.saving ? null :
              (v) => perform(context, () => app.setMemberPermission(m.id, v))),
        ])),
      if (app.isAdmin) ...[
        FilledButton.icon(onPressed: app.saving ? null : () => Navigator.push(context,
          MaterialPageRoute<void>(builder: (_) => const InviteScreen())),
          icon: const Icon(Icons.person_add_alt), label: const Text('Criar convite local')),
        const SizedBox(height: 24),
        if (app.invites.isNotEmpty) const SectionHeading('Convites'),
        for (final c in app.invites) SurfaceCard(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(c.emailDestino, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(c.estado == 'aceite' ? 'Aceite' : c.disponivel(app.clock()) ? 'Pendente' : 'Expirado'),
            const SizedBox(height: 6),
            Text('Válido até ${AppFormat.timestamp(c.expiraEm)}', style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8), SelectableText(c.codigo),
            TextButton.icon(icon: const Icon(Icons.copy, size: 18), label: const Text('Copiar código'),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: c.codigo));
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Código copiado. Só funciona nesta instalação.')));
              }),
          ])),
      ],
      const SizedBox(height: 20), const SectionHeading('Locais de armazenamento'),
      for (final l in app.locations) ActionCard(title: l.nome, subtitle: 'Local da família'),
      TextButton.icon(onPressed: !app.canEdit || app.saving ? null : () async {
        final name = await askText(context, 'Novo local', 'Nome do local');
        if (name != null && context.mounted) await perform(context, () => app.addLocation(name));
      }, icon: const Icon(Icons.add), label: const Text('Adicionar local')),
    ]));
  }
}

class InviteScreen extends StatefulWidget {
  const InviteScreen({super.key});
  @override
  State<InviteScreen> createState() => _InviteScreenState();
}
class _InviteScreenState extends State<InviteScreen> {
  final email = TextEditingController();
  final form = GlobalKey<FormState>();
  bool editing = false;
  @override
  void dispose() { email.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return FeaturePage(title: 'Convidar familiar', body: Form(key: form, child: ContentList(children: [
      const SectionHeading('Criar convite de demonstração'),
      const InfoBox('O email não será enviado. Para aceitar, termina esta sessão de '
        'demonstração e cria um novo perfil com o mesmo email e o código gerado.'),
      TextFormField(controller: email, keyboardType: TextInputType.emailAddress, maxLength: 190,
        decoration: const InputDecoration(labelText: 'Email do familiar'),
        validator: (v) => AppFormat.validEmail(v ?? '') ? null : 'Indica um email válido.'),
      const SizedBox(height: 20),
      SwitchListTile.adaptive(contentPadding: EdgeInsets.zero, title: const Text('Permitir edição'),
        subtitle: const Text('Adicionar alimentos, registar consumo e alterar compras.'),
        value: editing, onChanged: app.saving ? null : (v) => setState(() => editing = v)),
      const SizedBox(height: 24),
      FilledButton(onPressed: !app.isAdmin || app.saving ? null : () async {
        if (!form.currentState!.validate()) return;
        final ok = await perform(context, () => app.inviteMember(email.text, editing), success: 'Convite local criado.');
        if (ok && context.mounted) Navigator.pop(context);
      }, child: Text(app.saving ? 'A guardar...' : 'Criar convite')),
    ])));
  }
}
