import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organiza/application/organiza_store.dart';
import 'package:organiza/domain/models.dart';
import 'package:organiza/presentation/cards_page.dart';
import 'package:organiza/presentation/organiza_theme.dart';

void main() {
  testWidgets('pagar fatura pela tela debita a conta e mostra o histórico',
      (tester) async {
    final today = DateTime(2026, 9, 15, 10);
    await withClock(Clock.fixed(today), () async {
      tester.view.physicalSize = const Size(1440, 2200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final store =
          OrganizaStore.inMemory(clock: Clock.fixed(DateTime(2026, 9, 2, 10)));
      addTearDown(store.dispose);
      store.addAccount('Principal', 500000);
      store.addCreditCard(
          name: 'Roxinho',
          brand: CardBrand.mastercard,
          lastFour: '8421',
          limitInCents: 100000,
          closingDay: 10,
          dueDay: 17,
          colorValue: 0xFF245943);
      store.addCardPurchase(
          cardId: store.creditCards.single.id,
          description: 'Notebook',
          amountInCents: 30000,
          installments: 3);

      await tester.pumpWidget(MaterialApp(
        theme: OrganizaTheme.light(),
        home: Scaffold(
          body: ListenableBuilder(
            listenable: store,
            builder: (_, __) => CardsPage(
              store: store,
              hideValues: false,
              onAddCard: () {},
              onAddPurchase: (_) {},
              onManageInstallments: (_) {},
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.textContaining('Fatura de 10/09/2026'), findsOneWidget);
      await tester.tap(find.text('Pagar fatura'));
      await tester.pumpAndSettle();
      expect(find.text('R\$ 100,00'), findsWidgets);
      await tester.tap(find.text('Confirmar pagamento'));
      await tester.pumpAndSettle();

      expect(store.transactions.single.amountInCents, 10000);
      expect(find.text('Faturas pagas'), findsOneWidget);
      expect(find.byTooltip('Desfazer pagamento'), findsNothing);
      await tester.tap(find.text('Faturas pagas'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Desfazer pagamento'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
