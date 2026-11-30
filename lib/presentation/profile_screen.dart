import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/services.dart';
import '../app/app_scope.dart';
import 'common.dart';
import 'family_screens.dart';
import 'supabase_family_screen.dart';
import 'alerts_history_screens.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return FeaturePage(title: 'Perfil e família', body: ContentList(children: [
      SectionHeading(app.user?.nome ?? 'Perfil', subtitle: app.user?.email),
      const InfoBox('Este é um perfil de demonstração local, separado da tua conta autenticada no Supabase.'),
      ActionCard(title: 'Famílias no Supabase',
        subtitle: 'Consultar os dados reais associados à tua conta',
        onTap: () => Navigator.push(context, MaterialPageRoute<void>(
          builder: (_) => const SupabaseFamilyScreen()))),
      ActionCard(title: app.family?.nome ?? 'Família', subtitle: 'Membros, convites e locais',
        onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const FamilyScreen()))),
      ActionCard(title: 'Histórico alimentar', subtitle: 'Quem registou consumo ou desperdício',
        onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const HistoryScreen()))),
      const SizedBox(height: 12),
      ChoiceField<int>(label: 'Antecedência dos alertas neste dispositivo', value: app.alertDays,
        options: const {1: '1 dia', 3: '3 dias', 5: '5 dias', 7: '7 dias'},
        onChanged: app.saving ? null : (v) => perform(context, () => app.setAlertDays(v))),
      const InfoBox('Nesta primeira versão, a antecedência é uma preferência do dispositivo, '
        'partilhada pelos perfis de demonstração.'),
      OutlinedButton.icon(onPressed: app.saving ? null : () async {
        await Clipboard.setData(ClipboardData(text: app.exportDemoJson()));
        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Dados de demonstração copiados em JSON.')));
      }, icon: const Icon(Icons.copy_all_outlined), label: const Text('Copiar dados de demonstração')),
      const SizedBox(height: 12),
      FilledButton(onPressed: app.saving ? null : () async {
        final ok = await perform(context, () => app.selectDemoUser(null));
        if (ok && context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
      }, child: const Text('Trocar perfil de demonstração')),
      const SizedBox(height: 20),
      TextButton(onPressed: app.saving ? null : () async {
        final confirmed = await askConfirmation(context, 'Repor a demonstração?',
          'Todos os dados locais da ChompClock serão substituídos pelos exemplos iniciais. '
          'Copia os dados antes de continuar se precisares de os conservar.', confirmLabel: 'Repor dados');
        if (!confirmed || !context.mounted) return;
        final ok = await perform(context, app.resetDemo);
        if (ok && context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
      }, child: const Text('Repor dados de teste')),
      const SizedBox(height: 20),
      OutlinedButton.icon(
        onPressed: app.saving ? null : () async {
          await Supabase.instance.client.auth.signOut();
          if (context.mounted) {
            Navigator.of(context).popUntil((r) => r.isFirst);
          }
        },
        icon: const Icon(Icons.logout),
        label: const Text('Terminar sessão Supabase'),
      ),
      const SizedBox(height: 20),
      Text('ChompClock 0.1.0 · PBL 2026/2027\n'
        'Receitas, previsão de compras, notificações do sistema e API/MySQL ficam para as próximas versões.',
        style: Theme.of(context).textTheme.bodySmall),
    ]));
  }
}
