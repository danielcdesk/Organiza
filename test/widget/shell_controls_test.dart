import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organiza/application/organiza_store.dart';
import 'package:organiza/domain/models.dart';
import 'package:organiza/presentation/subscriptions_page.dart';
import 'package:organiza/presentation/basic_pages.dart';
import 'package:organiza/presentation/organiza_app.dart';

Future<OrganizaStore> _pumpApp(
  WidgetTester tester, {
  void Function(OrganizaStore store)? seed,
  double height = 1000,
}) async {
  tester.view.physicalSize = Size(1440, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final store = OrganizaStore.inMemory(
    clock: Clock.fixed(DateTime(2026, 9, 29, 12)),
  );
  addTearDown(store.dispose);
  store.saveProfile(name: 'Pessoa', incomeInCents: 100000);
  seed?.call(store);
  await tester.pumpWidget(OrganizaApp(store: store));
  await tester.pumpAndSettle();
  return store;
}

void main() {
  testWidgets('seletor de tema do topo troca e salva o tema', (tester) async {
    final store = await _pumpApp(tester);
    expect(find.byKey(const Key('theme-switcher')), findsOneWidget);

    await tester.tap(find.byKey(const Key('theme-switch-twilight')));
    await tester.pumpAndSettle();
    expect(store.themePreference, 'twilight');

    await tester.tap(find.byKey(const Key('theme-switch-light')));
    await tester.pumpAndSettle();
    expect(store.themePreference, 'light');
    expect(
      Theme.of(tester.element(find.byKey(const Key('theme-switcher'))))
          .brightness,
      Brightness.light,
    );
  });

  testWidgets('cartão de perfil abre menu com atalhos', (tester) async {
    await _pumpApp(tester);

    await tester.tap(find.byKey(const Key('sidebar-profile')));
    await tester.pumpAndSettle();
    expect(find.text('Perfil e configurações'), findsOneWidget);
    expect(find.text('Ocultar valores'), findsOneWidget);

    await tester.tap(find.byKey(const Key('profile-menu-values')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sidebar-profile')));
    await tester.pumpAndSettle();
    expect(find.text('Mostrar valores'), findsOneWidget);

    await tester.tap(find.byKey(const Key('profile-menu-settings')));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
  });

  testWidgets('sino mostra avisos e leva até a tela certa', (tester) async {
    await _pumpApp(tester, seed: (store) {
      store.addSubscription(
        name: 'Streaming',
        amountInCents: 3990,
        billingDay: 30,
        category: 'Lazer',
      );
    });

    final bell = find.byKey(const Key('notification-bell'));
    expect(
      find.descendant(of: bell, matching: find.text('1')),
      findsOneWidget,
    );
    await tester.tap(bell);
    await tester.pumpAndSettle();
    expect(find.text('Cobrança amanhã'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('alert-0')),
        matching: find.text('R\$ 39,90'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('alert-0')));
    await tester.pumpAndSettle();
    expect(find.byType(SubscriptionsPage), findsOneWidget);
  });

  testWidgets('sino sem avisos diz que está tudo em dia', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.byKey(const Key('notification-bell')));
    await tester.pumpAndSettle();
    expect(find.text('Tudo em dia por aqui'), findsOneWidget);
  });

  testWidgets('Finanças filtra por tipo com abas e por conta no seletor',
      (tester) async {
    await _pumpApp(tester, height: 2400, seed: (store) {
      store.addAccount('Banco A', 0);
      store.addAccount('Banco B', 0);
      store.addTransaction(
        accountId: store.accounts.first.id,
        type: TransactionType.income,
        amountInCents: 500000,
        description: 'Salário mensal',
        occurredOn: DateTime(DateTime.now().year, DateTime.now().month, 1),
      );
      store.addTransaction(
        accountId: store.accounts.last.id,
        type: TransactionType.expense,
        amountInCents: 12000,
        description: 'Padaria da esquina',
        occurredOn: DateTime(DateTime.now().year, DateTime.now().month, 2),
      );
    });
    await tester.tap(find.text('Finanças').first);
    await tester.pumpAndSettle();
    expect(find.text('Salário mensal'), findsOneWidget);
    expect(find.text('Padaria da esquina'), findsOneWidget);

    await tester.tap(find.byKey(const Key('expanded-tab-2')));
    await tester.pumpAndSettle();
    expect(find.text('Salário mensal'), findsNothing);
    expect(find.text('Padaria da esquina'), findsOneWidget);

    await tester.tap(find.byKey(const Key('expanded-tab-0')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('animated-select')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('select-option-1')));
    await tester.pumpAndSettle();
    expect(find.text('Salário mensal'), findsOneWidget);
    expect(find.text('Padaria da esquina'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('marcar desejo como comprado oferece registrar a despesa',
      (tester) async {
    final store = await _pumpApp(tester, height: 1400, seed: (store) {
      store.addAccount('Banco A', 100000);
      store.addShoppingItem(
          name: 'Fones', quantity: 2, estimatedUnitPriceInCents: 12500);
    });
    await tester.tap(find.text('Lista de desejos').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();

    expect(find.text('Registrar a compra?'), findsOneWidget);
    final amount =
        tester.widget<TextField>(find.byKey(const Key('purchase-amount')));
    expect(amount.controller!.text, '250,00');
    await tester.enterText(find.byKey(const Key('purchase-amount')), '239,90');
    await tester.tap(find.byKey(const Key('purchase-register')));
    await tester.pumpAndSettle();

    expect(store.shoppingItems.single.isPurchased, isTrue);
    expect(store.transactions.single.amountInCents, 23990);
    expect(store.transactions.single.category, 'Compras');
  });

  testWidgets('Aparência deixa a barra lateral transparente', (tester) async {
    final store = await _pumpApp(tester, height: 2400);
    await tester.tap(find.byKey(const Key('sidebar-profile')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-menu-settings')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('appearance-section')), findsOneWidget);
    expect(find.text('Deixar a barra lateral transparente'), findsOneWidget);
    expect(store.sidebarTransparent, isFalse);
    await tester.tap(find.byKey(const ValueKey('sidebar-transparent-toggle')));
    await tester.pumpAndSettle();
    expect(store.sidebarTransparent, isTrue);

    await tester.tap(find.byKey(const ValueKey('theme-option-gold')));
    await tester.pumpAndSettle();
    expect(store.themePreference, 'gold');
    expect(tester.takeException(), isNull);
  });
}

