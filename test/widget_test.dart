import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:chompclock/app/theme.dart';
import 'package:chompclock/presentation/common.dart';

// Testes de interface independentes do Supabase.
// Os testes antigos dependiam de um controlador da demonstração local.
void main() {
  testWidgets('A página mostra o título e o conteúdo', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: const FeaturePage(
          title: 'Inventário',
          body: Center(child: Text('Alimentos da família')),
        ),
      ),
    );

    expect(find.text('Inventário'), findsOneWidget);
    expect(find.text('Alimentos da família'), findsOneWidget);
  });

  testWidgets('O cartão executa a ação ao tocar', (tester) async {
    var toques = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: Scaffold(
          body: ActionCard(
            title: 'Lista de compras',
            subtitle: 'Produtos que faltam',
            onTap: () => toques++,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Lista de compras'));
    await tester.pump();

    expect(toques, 1);
  });

  testWidgets('O aviso informativo mostra a mensagem', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: const Scaffold(
          body: InfoBox('Validade próxima do fim'),
        ),
      ),
    );

    expect(find.text('Validade próxima do fim'), findsOneWidget);
    expect(find.byIcon(Icons.info_outline), findsOneWidget);
  });

  testWidgets('O estado vazio apresenta título e descrição', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: const Scaffold(
          body: EmptyState(
            'Sem alimentos',
            'Adiciona o primeiro alimento ao inventário.',
          ),
        ),
      ),
    );

    expect(find.text('Sem alimentos'), findsOneWidget);
    expect(
      find.text('Adiciona o primeiro alimento ao inventário.'),
      findsOneWidget,
    );
  });
}
