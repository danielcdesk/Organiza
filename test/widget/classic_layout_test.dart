import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organiza/application/organiza_store.dart';
import 'package:organiza/domain/models.dart';
import 'package:organiza/presentation/basic_pages.dart';
import 'package:organiza/presentation/cards_page.dart';
import 'package:organiza/presentation/goals_page.dart';
import 'package:organiza/presentation/organiza_theme.dart';
import 'package:organiza/presentation/shopping_page.dart';

OrganizaStore _seeded() {
  final store =
      OrganizaStore.inMemory(clock: Clock.fixed(DateTime(2026, 9, 2)));
  store.addAccount('Conta principal', 100000);
  store.addTransaction(
    accountId: store.accounts.single.id,
    type: TransactionType.expense,
    amountInCents: 12500,
    description: 'Mercado',
  );
  store.addCreditCard(
      name: 'Principal',
      brand: CardBrand.visa,
      lastFour: '4242',
      limitInCents: 500000,
      closingDay: 10,
      dueDay: 17,
      colorValue: 0xFF245943);
  store.addCardPurchase(
      cardId: store.creditCards.single.id,
      description: 'Notebook',
      amountInCents: 30000,
      installments: 3);
  store.addFinancialGoal(
      name: 'Viagem', targetInCents: 100000, initialSavedInCents: 20000);
  store.addShoppingItem(name: 'Fones', quantity: 1);
  return store;
}

List<Widget> _pages(OrganizaStore store) => [
      TransactionsPage(
        store: store,
        hideValues: false,
        onAdd: () {},
        onDelete: (_) {},
        onSettledChanged: (_, __) {},
      ),
      CardsPage(
        store: store,
        hideValues: false,
        onAddCard: () {},
        onAddPurchase: (_) {},
        onManageInstallments: (_) {},
      ),
      PlanningPage(
        store: store,
        onAdd: () {},
        onDeleteTask: (_) async {},
        onAddBudget: () {},
        onDeleteBudget: (_) {},
        onCancelSalary: (_) {},
      ),
      GoalsPage(
        store: store,
        hideValues: false,
        onAdd: () {},
        onContribute: (_) {},
        onDelete: (_) {},
      ),
      ShoppingPage(
        store: store,
        hideValues: false,
        onAdd: () {},
        onEdit: (_) {},
        onDelete: (_) async {},
      ),
    ];

void main() {
  // Texto que só existe em cada layout, na ordem das páginas acima.
  const classicMarkers = [
    'Entradas confirmadas',
    '0 na fatura atual · 1 no histórico',
    'Quanto entra por mês',
    'Patrimônio reservado',
    'Do planejamento ao fluxo',
  ];
  const newMarkers = [
    'Nova receita',
    '0 na fatura atual · 1 no histórico · 0 faturas pagas',
    'Divisões da renda (3)',
    'Reservado nas metas',
    'Falta comprar',
  ];

  for (final classic in [false, true]) {
    for (final width in [1280.0, 390.0]) {
      testWidgets(
          'layout ${classic ? 'clássico' : 'novo'} nas cinco telas ($width)',
          (tester) async {
        tester.view.physicalSize = Size(width, 2400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final store = _seeded();
        addTearDown(store.dispose);
        store.saveClassicLayoutPreference(classic);
        expect(store.classicLayout, classic);

        final pages = _pages(store);
        for (var i = 0; i < pages.length; i++) {
          await tester.pumpWidget(MaterialApp(
            theme: OrganizaTheme.dark(),
            home: Scaffold(body: pages[i]),
          ));
          await tester.pumpAndSettle();
          expect(find.text(classicMarkers[i]),
              classic ? findsWidgets : findsNothing,
              reason: classicMarkers[i]);
          expect(find.text(newMarkers[i]),
              classic ? findsNothing : findsWidgets,
              reason: newMarkers[i]);
          expect(tester.takeException(), isNull);
        }
      });
    }
  }

  testWidgets('chave de Aparência liga o layout clássico', (tester) async {
    var value = false;
    await tester.pumpWidget(MaterialApp(
      theme: OrganizaTheme.dark(),
      home: Scaffold(
        body: SingleChildScrollView(
          child: StatefulBuilder(
            builder: (context, setState) => AppearanceSection(
              themePreference: 'dark',
              onThemeChanged: (_) {},
              classicLayout: value,
              onClassicLayoutChanged: (next) => setState(() => value = next),
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Layout clássico'), findsOneWidget);
    final toggle = find.byKey(const ValueKey('classic-layout-toggle'));
    await tester.ensureVisible(toggle);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(value, isTrue);
  });
}
