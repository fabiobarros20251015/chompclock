import 'package:flutter/material.dart';

import 'application/app_controller.dart';
import 'app/chompclock_app.dart';
import 'app/theme.dart';
import 'data/app_repository.dart';

import 'package:supabase_flutter/supabase_flutter.dart';


Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://fchjeqocrllcfylqdrwm.supabase.co',
    publishableKey: 'sb_publishable_yn1P6zuNS-pWmxOZx_Wo6g_4-OQtT0L',
  );
  runApp(const BootstrapApp());
}

class BootstrapApp extends StatefulWidget {
  const BootstrapApp({super.key});
  @override
  State<BootstrapApp> createState() => _BootstrapAppState();
}
class _BootstrapAppState extends State<BootstrapApp> {
  late final AppController controller;
  late Future<void> initialization;
  @override
  void initState() {
    super.initState();
    controller = AppController(LocalAppRepository());
    initialization = controller.initialize();
  }
  @override
  void dispose() { controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => FutureBuilder<void>(future: initialization,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.done && !snapshot.hasError) {
        return ChompClockApp(controller: controller);
      }
      return MaterialApp(debugShowCheckedModeBanner: false, theme: buildTheme(),
        home: Scaffold(body: SafeArea(child: Center(child: Padding(
          padding: const EdgeInsets.all(28), child: snapshot.hasError
            ? Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.storage_outlined, size: 42), const SizedBox(height: 18),
                const Text('Não foi possível abrir os dados locais.', textAlign: TextAlign.center),
                const SizedBox(height: 12),
                const Text('Os dados existentes não foram apagados. '
                  'Verifica o armazenamento do dispositivo e tenta novamente.', textAlign: TextAlign.center),
                const SizedBox(height: 24),
                FilledButton(onPressed: () => setState(() => initialization = controller.initialize()),
                  child: const Text('Tentar novamente')),
              ])
            : const Column(mainAxisSize: MainAxisSize.min, children: [
                CircularProgressIndicator(), SizedBox(height: 20), Text('A abrir a ChompClock...')]),
        )))));
    });
}
