import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../presentation/supabase_access_screen.dart';
import '../presentation/supabase_family_screen.dart';
import 'theme.dart';

/// Aplicação ligada apenas ao Supabase.
class ChompClockApp extends StatelessWidget {
  const ChompClockApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'ChompClock',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        locale: const Locale('pt', 'PT'),
        supportedLocales: const [Locale('pt', 'PT')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const SessionGate(),
      );
}

/// As alterações da sessão atualizam automaticamente o ecrã de entrada.
class SessionGate extends StatelessWidget {
  const SessionGate({super.key});

  @override
  Widget build(BuildContext context) => StreamBuilder<AuthState>(
        stream: Supabase.instance.client.auth.onAuthStateChange,
        builder: (context, snapshot) {
          final session = Supabase.instance.client.auth.currentSession;
          if (session == null) return const SupabaseAccessScreen();
          return SupabaseFamilyScreen(key: ValueKey(session.user.id));
        },
      );
}
