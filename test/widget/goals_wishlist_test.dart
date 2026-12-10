import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organiza/application/organiza_store.dart';
import 'package:organiza/domain/models.dart';
import 'package:organiza/presentation/goals_page.dart';
import 'package:organiza/presentation/organiza_theme.dart';
import 'package:organiza/presentation/shopping_page.dart';

void main() {
  for (final width in [1280.0, 390.0]) {
    testWidgets('metas separam andamento e concluídas ($width)',
        (tester) async {
      tester.view.physicalSize = Size(width, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store =
          OrganizaStore.inMemory(clock: Clock.fixed(DateTime(2026, 9, 2)));
      addTearDown(store.dispose);
      store.addFinancialGoal(
          name: 'Viagem',
          targetInCents: 1200000,
          initialSavedInCents: 0,
          deadline: DateTime(2027, 9, 2));
      store.addFinancialGoal(
          name: 'Celular',
          targetInCents: 100000,
          initialSavedInCents: 100000);
      var added = 0;
      await tester.pumpWidget(MaterialApp(
        theme: OrganizaTheme.dark(),
        home: Scaffold(
          body: GoalsPage(
            store: store,
            hideValues: false,
            onAdd: () => added++,
            onContribute: (_) {},
            onDelete: (_) {},
          ),
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('goals-hero')), findsOneWidget);
      expect(find.text('Reservado nas metas'), findsOneWidget);
      expect(find.text('Em andamento (1)'), findsOneWidget);
      expect(find.text('Concluídas (1)'), findsOneWidget);
      expect(find.text('1 de 2'), findsOneWidget);
      expect(find.text('Guardar por mês'), findsOneWidget);
      expect(find.text('Objetivo alcançado'), findsOneWidget);
      await tester.tap(find.text('Nova meta'));
      expect(added, 1);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('lista de desejos agrupa por prioridade e comprados no fim',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = OrganizaStore.inMemory();
    addTearDown(store.dispose);
    store.addShoppingItem(
        name: 'Fones',
        quantity: 2,
        estimatedUnitPriceInCents: 12500,
        priority: ShoppingPriority.high);
    store.addShoppingItem(
        name: 'Livro',
        quantity: 1,
        estimatedUnitPriceInCents: 5000,
        priority: ShoppingPriority.low);
    store.addShoppingItem(name: 'Cabo', quantity: 1);
    store.setShoppingItemPurchased(
        store.shoppingItems.firstWhere((i) => i.name == 'Cabo').id, true);
    await tester.pumpWidget(MaterialApp(
      theme: OrganizaTheme.dark(),
      home: Scaffold(
        body: ShoppingPage(
          store: store,
          hideValues: false,
          onAdd: () {},
          onEdit: (_) {},
          onDelete: (_) async {},
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Falta comprar'), findsOneWidget);
    expect(find.text('R\$ 300,00'), findsOneWidget);
    expect(find.text('em 2 itens na lista'), findsOneWidget);
    final high = tester.getTopLeft(find.text('Prioridade alta (1)')).dy;
    final low = tester.getTopLeft(find.text('Pode esperar (1)')).dy;
    final bought = tester.getTopLeft(find.text('Comprados (1)')).dy;
    expect(high, lessThan(low));
    expect(low, lessThan(bought));

    await tester.tap(find.text('Na lista'));
    await tester.pumpAndSettle();
    expect(find.text('Comprados (1)'), findsNothing);
    expect(find.text('Fones'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
