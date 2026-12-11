import 'package:flutter/material.dart';

import 'supabase_alertas_screen.dart';

/// Botão pronto a colocar no ecrã da família ou do inventário.
/// Pode receber a familia selecionada, ou mostrar todas as familias da conta.
class SupabaseAlertasButton extends StatelessWidget {
  const SupabaseAlertasButton({
    super.key,
    this.familiaId,
  });

  final int? familiaId;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF525B66),
        minimumSize: const Size.fromHeight(48),
      ),
      onPressed: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => SupabaseAlertasScreen(familiaId: familiaId),
          ),
        );
      },
      icon: const Icon(Icons.notifications_none_outlined),
      label: const Text('Alertas de validade'),
    );
  }
}
