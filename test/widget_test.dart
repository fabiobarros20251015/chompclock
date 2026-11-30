import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:chompclock/app/chompclock_app.dart';
import 'package:chompclock/application/app_controller.dart';
import 'package:chompclock/data/app_repository.dart';
import 'package:chompclock/data/demo_seed.dart';

void main() {
  Future<AppController> controller({int? user}) async {
    final now = DateTime(2026, 11, 10, 10);
    final app = AppController(MemoryAppRepository(createDemoState(now: now)), clock: () => now);
    await app.initialize();
    if (user != null) await app.selectDemoUser(user);
    return app;
  }

  testWidgets('entrada identifica demonstração local', (tester) async {
    final app = await controller();
    await tester.pumpWidget(ChompClockApp(controller: app));
    await tester.pumpAndSettle();
    expect(find.text('Experimentar a aplicação'), findsOneWidget);
    expect(find.textContaining('Não há autenticação real'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
  });

  testWidgets('navega para formulário de alimento', (tester) async {
    final app = await controller(user: 1);
    await tester.pumpWidget(ChompClockApp(controller: app));
    await tester.pumpAndSettle();
    final button = find.widgetWithText(FilledButton, 'Adicionar alimento');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('Regista o que compraste'), findsOneWidget);
    expect(find.text('Guardar alimento'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
  });

  testWidgets('membro de consulta tem botão de escrita desativado', (tester) async {
    final app = await controller(user: 3);
    await tester.pumpWidget(ChompClockApp(controller: app));
    await tester.pumpAndSettle();
    final button = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Adicionar alimento'));
    expect(button.onPressed, isNull);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
  });

  testWidgets('ecrã inicial adapta-se a 320 px', (tester) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final app = await controller(user: 1);
    await tester.pumpWidget(ChompClockApp(controller: app));
    await tester.pumpAndSettle();
    expect(find.text('O que há em casa?'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
  });
}
