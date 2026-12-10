import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organiza/application/organiza_store.dart';
import 'package:organiza/domain/models.dart';
import 'package:organiza/presentation/cards_page.dart';
import 'package:organiza/presentation/liquid_glass.dart';
import 'package:organiza/presentation/organiza_theme.dart';

void main() {
  for (final width in [1440.0, 390.0]) {
    testWidgets('carteira troca para o próximo cartão ao clicar ($width)',
        (tester) async {
      tester.view.physicalSize = Size(width, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final store =
          OrganizaStore.inMemory(clock: Clock.fixed(DateTime(2026, 9, 2)));
      addTearDown(store.dispose);
      for (final (name, last) in [('Roxinho', '1111'), ('Azul', '2222')]) {
        store.addCreditCard(
            name: name,
            brand: CardBrand.visa,
            lastFour: last,
            limitInCents: 100000,
            closingDay: 10,
            dueDay: 17,
            colorValue: 0xFF245943);
      }

      await tester.pumpWidget(MaterialApp(
        theme: OrganizaTheme.dark(),
        home: Scaffold(
          body: CardsPage(
            store: store,
            hideValues: false,
            onAddCard: () {},
            onAddPurchase: (_) {},
            onManageInstallments: (_) {},
          ),
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.byType(LiquidFill), findsNothing, reason: 'sem água');
      expect(find.text('1 de 2 · toque para trocar'), findsOneWidget);
      await tester.tap(find.text('1 de 2 · toque para trocar'));
      await tester.pumpAndSettle();
      expect(find.text('2 de 2 · toque para trocar'), findsOneWidget);
      await tester.tap(find.text('2 de 2 · toque para trocar'));
      await tester.pumpAndSettle();
      expect(find.text('1 de 2 · toque para trocar'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('lista ao lado escolhe o cartão e a carteira anima a troca',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store =
        OrganizaStore.inMemory(clock: Clock.fixed(DateTime(2026, 9, 2)));
    addTearDown(store.dispose);
    for (final (name, last) in [
      ('Roxinho', '1111'),
      ('Azul', '2222'),
      ('Verde', '3333'),
    ]) {
      store.addCreditCard(
          name: name,
          brand: CardBrand.visa,
          lastFour: last,
          limitInCents: 100000,
          closingDay: 10,
          dueDay: 17,
          colorValue: 0xFF245943);
    }
    await tester.pumpWidget(MaterialApp(
      theme: OrganizaTheme.dark(),
      home: Scaffold(
        body: CardsPage(
          store: store,
          hideValues: false,
          onAddCard: () {},
          onAddPurchase: (_) {},
          onManageInstallments: (_) {},
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Cartões na carteira'), findsOneWidget);

    final azul = store.creditCards[1].id;
    final before = tester.getRect(find.byKey(ValueKey('wallet-card-$azul')));
    await tester.tap(find.byKey(ValueKey('card-option-$azul')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    // No meio da troca o novo cartão está subindo de trás.
    final rising = tester.getRect(find.byKey(ValueKey('wallet-card-$azul')));
    expect(rising.top, lessThan(before.top));
    await tester.pumpAndSettle();
    expect(find.text('2 de 3 · toque para trocar'), findsOneWidget);
    expect(find.byKey(ValueKey('wallet-front-$azul')), findsOneWidget);

    // Setas do teclado também trocam.
    await tester.tap(find.byKey(ValueKey('wallet-front-$azul')));
    await tester.pumpAndSettle();
    expect(find.text('3 de 3 · toque para trocar'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(find.text('2 de 3 · toque para trocar'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
