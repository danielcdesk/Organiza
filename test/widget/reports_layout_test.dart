import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organiza/application/organiza_store.dart';
import 'package:organiza/domain/models.dart';
import 'package:organiza/presentation/organiza_theme.dart';
import 'package:organiza/presentation/reports_page.dart';

void main() {
  testWidgets('maiores gastos com quatro itens não estoura no desktop',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = OrganizaStore.inMemory();
    addTearDown(store.dispose);
    store.addAccount('Conta', 1000000);
    final today = DateTime.now();
    for (final (name, cents) in [
      ('Aluguel', 180000),
      ('Supermercado', 48790),
      ('Farmácia', 12990),
      ('Transporte', 9990),
    ]) {
      store.addTransaction(
        accountId: store.accounts.first.id,
        type: TransactionType.expense,
        amountInCents: cents,
        description: name,
        category: 'Outros',
        occurredOn: DateTime(today.year, today.month, 1),
      );
    }

    await tester.pumpWidget(MaterialApp(
      theme: OrganizaTheme.light(),
      home: Scaffold(
        body: ReportsPage(
          store: store,
          hideValues: false,
          onExport: (_, __) async {},
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Maiores gastos'), findsOneWidget);
    expect(find.text('Transporte'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('evolução mensal mostra mira e valor ao tocar no gráfico',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = OrganizaStore.inMemory();
    addTearDown(store.dispose);
    store.addAccount('Conta', 0);
    final today = DateTime.now();
    store.addTransaction(
      accountId: store.accounts.first.id,
      type: TransactionType.income,
      amountInCents: 250000,
      description: 'Salário',
      occurredOn: DateTime(today.year, today.month, 1),
    );

    Future<void> pump({required bool hide}) async {
      await tester.pumpWidget(MaterialApp(
        theme: OrganizaTheme.dark(),
        home: Scaffold(
          body: ReportsPage(
            store: store,
            hideValues: hide,
            onExport: (_, __) async {},
          ),
        ),
      ));
      await tester.pumpAndSettle();
    }

    await pump(hide: false);
    final chart = find.byKey(const Key('trend-chart'));
    expect(find.byKey(const Key('trend-tooltip')), findsNothing);
    await tester.tapAt(tester.getTopRight(chart) + const Offset(-2, 40));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('trend-tooltip')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('trend-tooltip')),
        matching: find.text('R\$ 2.500,00'),
      ),
      findsOneWidget,
    );

    await pump(hide: true);
    await tester.tapAt(tester.getTopRight(chart) + const Offset(-2, 40));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const Key('trend-tooltip')),
        matching: find.text('••••••'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
