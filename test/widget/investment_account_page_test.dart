import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organiza/application/organiza_store.dart';
import 'package:organiza/domain/models.dart';
import 'package:organiza/presentation/basic_pages.dart';
import 'package:organiza/presentation/dialogs.dart';

void main() {
  Future<AccountInput?> openDialog(WidgetTester tester,
      {Account? account}) async {
    AccountInput? result;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async => result = await showDialog<AccountInput>(
              context: context,
              builder: (_) => AccountDialog(
                  account: account,
                  currentBalanceCents: account?.openingBalanceInCents),
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    return result;
  }

  testWidgets('nova conta começa como conta corrente e aceita investimento',
      (tester) async {
    AccountInput? result;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async => result = await showDialog<AccountInput>(
              context: context,
              builder: (_) => const AccountDialog(),
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    expect(find.text('Conta corrente'), findsOneWidget);
    expect(find.text('Investimento'), findsOneWidget);
    expect(find.textContaining('Fica fora do saldo disponível'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('account-kind-investment')));
    await tester.pumpAndSettle();
    expect(
        find.textContaining('Fica fora do saldo disponível'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'Nome'), 'Corretora');
    await tester.tap(find.text('Salvar conta'));
    await tester.pumpAndSettle();
    expect(result?.kind, AccountKind.investment);
    expect(result?.name, 'Corretora');
  });

  testWidgets('editar conta de investimento mostra o tipo marcado',
      (tester) async {
    await openDialog(
      tester,
      account: Account(
        id: 'a',
        name: 'Caixinha',
        openingBalanceInCents: 1000,
        createdAt: DateTime(2026, 12, 1),
        kind: AccountKind.investment,
      ),
    );
    final segmented = tester.widget<SegmentedButton<AccountKind>>(
        find.byType(SegmentedButton<AccountKind>));
    expect(segmented.selected, {AccountKind.investment});
  });

  for (final width in [1280.0, 390.0]) {
    testWidgets('contas separam o dia a dia dos investimentos em $width',
        (tester) async {
      tester.view.physicalSize = Size(width, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final store = OrganizaStore.inMemory();
      addTearDown(store.dispose);
      store.addAccount('Nubank', 100000);
      store.addAccount('Corretora', 500000, kind: AccountKind.investment);

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: AccountsPage(
            store: store,
            hideValues: false,
            onAdd: () {},
            onDelete: (_) {},
            onEditBalance: (_) {},
            onEdit: (_) {},
          ),
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Contas do dia a dia'), findsOneWidget);
      expect(find.text('Contas de investimento'), findsOneWidget);
      expect(find.text('Fora do saldo disponível'), findsOneWidget);
      final daily = tester.getTopLeft(find.text('Nubank'));
      final invest = tester.getTopLeft(find.text('Corretora'));
      expect(invest.dy, greaterThan(daily.dy));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('sem conta de investimento não mostra a seção', (tester) async {
    final store = OrganizaStore.inMemory();
    addTearDown(store.dispose);
    store.addAccount('Nubank', 100000);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: AccountsPage(
          store: store,
          hideValues: false,
          onAdd: () {},
          onDelete: (_) {},
          onEditBalance: (_) {},
          onEdit: (_) {},
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Contas de investimento'), findsNothing);
  });
}
