import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '../application/app_controller.dart';
import '../presentation/access_screen.dart';
import '../presentation/supabase_access_screen.dart';
import '../presentation/supabase_family_screen.dart';
import '../presentation/home_screen.dart';
import '../presentation/inventory_screens.dart';
import '../presentation/shopping_screens.dart';
import '../presentation/profile_screen.dart';
import '../presentation/alerts_history_screens.dart';
import 'app_scope.dart';
import 'theme.dart';

class ChompClockApp extends StatelessWidget {
  final AppController controller;
  const ChompClockApp({super.key, required this.controller});
  @override
  Widget build(BuildContext context) => AppScope(controller: controller,
    child: MaterialApp(title: 'ChompClock', debugShowCheckedModeBanner: false,
      theme: buildTheme(), locale: const Locale('pt', 'PT'),
      supportedLocales: const [Locale('pt', 'PT')],
      localizationsDelegates: const [GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
      home: const SessionGate()));
}

/// O utilizador autenticado vê primeiro as suas famílias reais no Supabase.
/// A demonstração local continua acessível, mas fica explicitamente separada.
class SessionGate extends StatelessWidget {
  const SessionGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = Supabase.instance.client.auth.currentSession;
        if (session == null) return const SupabaseAccessScreen();
        return AuthenticatedArea(key: ValueKey(session.user.id));
      },
    );
  }
}

class AuthenticatedArea extends StatefulWidget {
  const AuthenticatedArea({super.key});

  @override
  State<AuthenticatedArea> createState() => _AuthenticatedAreaState();
}

class _AuthenticatedAreaState extends State<AuthenticatedArea> {
  bool modoDemo = false;

  @override
  Widget build(BuildContext context) {
    if (!modoDemo) {
      return SupabaseFamilyScreen(
        onOpenDemo: () => setState(() => modoDemo = true),
      );
    }
    final app = AppScope.of(context);
    if (app.user == null || app.family == null) return const AccessScreen();
    return const MainShell();
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}
class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int tab = 0;
  Timer? timer;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) AppScope.of(context).refreshDate();
    });
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) AppScope.of(context).refreshDate();
  }
  @override
  void dispose() { timer?.cancel(); WidgetsBinding.instance.removeObserver(this); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('ChompClock'), actions: [
        IconButton(tooltip: 'Alertas de validade', onPressed: () => Navigator.push(context,
          MaterialPageRoute<void>(builder: (_) => const AlertsScreen())),
          icon: const Icon(Icons.notifications_none)),
        IconButton(tooltip: 'Perfil e família', onPressed: () => Navigator.push(context,
          MaterialPageRoute<void>(builder: (_) => const ProfileScreen())),
          icon: const Icon(Icons.person_outline)), const SizedBox(width: 6),
      ]),
      body: SafeArea(top: false, child: Column(children: [
        if (app.saving) const LinearProgressIndicator(minHeight: 2),
        Expanded(child: IndexedStack(index: tab, children: [
          HomeScreen(openInventory: () => setState(() => tab = 1),
            openShopping: () => setState(() => tab = 2)),
          const InventoryScreen(), const ShoppingScreen(),
        ])),
      ])),
      bottomNavigationBar: NavigationBar(selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i), destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Início'),
          NavigationDestination(icon: Icon(Icons.inventory_2_outlined), selectedIcon: Icon(Icons.inventory_2), label: 'Inventário'),
          NavigationDestination(icon: Icon(Icons.shopping_basket_outlined), selectedIcon: Icon(Icons.shopping_basket), label: 'Compras'),
        ]),
    );
  }
}
