import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organiza/application/organiza_store.dart';
import 'package:organiza/presentation/insights_page.dart';
import 'package:organiza/presentation/organiza_app.dart';
import 'package:organiza/presentation/organiza_theme.dart';

void main() {
  final fixed = Clock.fixed(DateTime(2026, 12, 22, 12));

  Future<OrganizaStore> pumpPage(
    WidgetTester tester, {
    Size size = const Size(1280, 1600),
    bool hideValues = false,
    void Function(OrganizaStore store)? seed,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = OrganizaStore.inMemory(clock: fixed);
    addTearDown(store.dispose);
    seed?.call(store);
    await withClock(fixed, () async {
      await tester.pumpWidget(MaterialApp(
        theme: OrganizaTheme.dark(),
        home: Scaffold(
          body: InsightsPage(store: store, hideValues: hideValues),
        ),
      ));
      await tester.pumpAndSettle();
    });
    return store;
  }

  void twoSubscriptions(OrganizaStore store) {
    store.addSubscription(
      name: 'Streaming',
      amountInCents: 5000,
      billingDay: 15,
      category: 'Lazer',
    );
    store.addSubscription(
      name: 'Academia',
      amountInCents: 10000,
      billingDay: 15,
      category: 'Saúde',
    );
  }

  testWidgets('mostra achados com contagem', (tester) async {
    await pumpPage(tester, seed: twoSubscriptions);
    expect(find.text('Análises'), findsOneWidget);
    expect(find.text('2 assinaturas custam por ano'), findsOneWidget);
    expect(find.text('R\$ 1.800,00'), findsOneWidget);
    expect(find.text('1 achado este mês'), findsOneWidget);
  });

  testWidgets('estado vazio', (tester) async {
    await pumpPage(tester);
    expect(find.text('Tudo em ordem por aqui'), findsOneWidget);
    expect(find.text('Nenhum achado este mês'), findsOneWidget);
  });

  testWidgets('oculta valores', (tester) async {
    await pumpPage(tester, hideValues: true, seed: twoSubscriptions);
    expect(find.text('R\$ 1.800,00'), findsNothing);
    expect(find.textContaining('R\$'), findsNothing);
    expect(find.text('••••••'), findsWidgets);
  });

  testWidgets('cabe em tela estreita', (tester) async {
    await pumpPage(tester, size: const Size(360, 800), seed: (store) {
      store.addFinancialGoal(
        name: 'Viagem de fim de ano para a casa dos avós no interior',
        targetInCents: 1200000,
        initialSavedInCents: 20000,
        deadline: DateTime(2027, 4, 30),
      );
    });
    expect(tester.takeException(), isNull);
    expect(find.textContaining('Guarde por mês para Viagem'), findsOneWidget);
  });

  testWidgets('menu lateral abre Análises', (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = OrganizaStore.inMemory(clock: fixed);
    addTearDown(store.dispose);
    store.saveProfile(name: 'Pessoa', incomeInCents: 100000);
    await tester.pumpWidget(OrganizaApp(store: store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Análises').first);
    await tester.pumpAndSettle();
    expect(find.byType(InsightsPage), findsOneWidget);
  });
}
