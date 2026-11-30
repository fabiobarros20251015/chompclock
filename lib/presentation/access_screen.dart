import 'package:flutter/material.dart';
import '../app/app_scope.dart';
import '../app/theme.dart';
import '../core/formatters.dart';
import 'common.dart';

class AccessScreen extends StatelessWidget {
  const AccessScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return FeaturePage(title: 'ChompClock', body: ContentList(children: [
      Container(padding: const EdgeInsets.all(26),
        decoration: BoxDecoration(color: AppColors.soft, borderRadius: BorderRadius.circular(22)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.schedule, size: 38, color: AppColors.primary),
          const SizedBox(height: 20),
          Text('Os alimentos da tua casa,\nsempre organizados.',
            style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 12), const Text('Gere melhor. Desperdiça menos.'),
        ])),
      const SizedBox(height: 24),
      const SectionHeading('Experimentar a aplicação', subtitle: 'Versão 0.1 · Dados locais de demonstração'),
      const InfoBox('Estes perfis servem para testar a aplicação e as permissões. '
        'Não há autenticação real, envio de emails ou sincronização entre telemóveis.'),
      for (final u in app.users)
        ActionCard(title: u.nome, subtitle: u.email,
          onTap: app.saving ? null : () => perform(context, () => app.selectDemoUser(u.id))),
      const SizedBox(height: 8),
      FilledButton(onPressed: app.saving ? null : () => Navigator.push(context,
        MaterialPageRoute<void>(builder: (_) => const CreateDemoProfileScreen())),
        child: const Text('Criar perfil local ou aceitar convite')),
    ]));
  }
}

class CreateDemoProfileScreen extends StatefulWidget {
  const CreateDemoProfileScreen({super.key});
  @override
  State<CreateDemoProfileScreen> createState() => _CreateDemoProfileScreenState();
}
class _CreateDemoProfileScreenState extends State<CreateDemoProfileScreen> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final email = TextEditingController();
  final family = TextEditingController();
  final code = TextEditingController();
  bool joining = false;
  @override
  void dispose() { name.dispose(); email.dispose(); family.dispose(); code.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return FeaturePage(title: 'Perfil de demonstração', body: Form(key: form,
      child: ContentList(children: [
        const SectionHeading('Criar ou aderir a uma família'),
        const InfoBox('Usa dados fictícios. O convite só funciona nesta instalação. '
          'Nenhuma palavra-passe é pedida ou guardada.'),
        TextFormField(controller: name, maxLength: 120,
          decoration: const InputDecoration(labelText: 'Nome'),
          validator: (v) => v == null || v.trim().isEmpty ? 'Indica o nome.' : null),
        const SizedBox(height: 12),
        TextFormField(controller: email, maxLength: 190,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'Email de demonstração'),
          validator: (v) => AppFormat.validEmail(v ?? '') ? null : 'Indica um email válido.'),
        const SizedBox(height: 12),
        SwitchListTile.adaptive(contentPadding: EdgeInsets.zero,
          title: const Text('Tenho um código de convite'), value: joining,
          onChanged: app.saving ? null : (v) => setState(() => joining = v)),
        const SizedBox(height: 12),
        if (joining)
          TextFormField(controller: code, textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(labelText: 'Código do convite'),
            validator: (v) => joining && (v == null || v.trim().isEmpty) ? 'Indica o código.' : null)
        else
          TextFormField(controller: family, maxLength: 120,
            decoration: const InputDecoration(labelText: 'Nome da família'),
            validator: (v) => !joining && (v == null || v.trim().isEmpty) ? 'Indica a família.' : null),
        const SizedBox(height: 24),
        FilledButton(onPressed: app.saving ? null : () async {
          if (!form.currentState!.validate()) return;
          final ok = await perform(context, () => app.createDemoProfile(name: name.text,
            email: email.text, familyName: family.text, inviteCode: joining ? code.text : ''));
          if (ok && context.mounted) Navigator.pop(context);
        }, child: Text(app.saving ? 'A guardar...' : joining ? 'Aceitar convite local' : 'Criar família local')),
      ])));
  }
}
