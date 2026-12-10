import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organiza/application/organiza_store.dart';
import 'package:organiza/domain/models.dart';
import 'package:organiza/presentation/organiza_theme.dart';
import 'package:organiza/presentation/pet_card.dart';

void main() {
  OrganizaStore store0() => OrganizaStore.inMemory(
        clock: Clock.fixed(DateTime(2026, 9, 29, 12)),
      );

  Future<void> pump(WidgetTester tester, OrganizaStore store) async {
    tester.view.physicalSize = const Size(900, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: OrganizaTheme.dark(),
        home: Scaffold(
          body: ListenableBuilder(
            listenable: store,
            builder: (context, _) => SingleChildScrollView(
              child: PetCard(store: store),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('pet fica cansado sem movimento e feliz quando sobra dinheiro',
      (tester) async {
    final store = store0();
    addTearDown(store.dispose);
    await pump(tester, store);

    expect(find.text('Cofrinho'), findsOneWidget);
    expect(find.text('Cansado'), findsOneWidget);
    expect(find.text('Visuais: 1 de 5'), findsOneWidget);

    store.addAccount('Conta', 0);
    final account = store.accounts.single.id;
    store.addTransaction(
      accountId: account,
      type: TransactionType.income,
      amountInCents: 500000,
      description: 'Salário',
      occurredOn: DateTime(2026, 9, 5),
    );
    store.addTransaction(
      accountId: account,
      type: TransactionType.expense,
      amountInCents: 100000,
      description: 'Mercado',
      occurredOn: DateTime(2026, 9, 6),
    );
    await tester.pumpAndSettle();

    expect(find.text('Feliz'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('visual bloqueado não pode ser escolhido; nome é salvo',
      (tester) async {
    final store = store0();
    addTearDown(store.dispose);
    await pump(tester, store);

    await tester.tap(find.byTooltip('Personalizar pet'));
    await tester.pumpAndSettle();
    expect(find.text('Seu pet'), findsOneWidget);

    await tester.tap(find.byKey(const Key('pet-skin-saver')));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('pet-name')), 'Bolota');
    await tester.tap(find.byKey(const Key('pet-save')));
    await tester.pumpAndSettle();

    expect(store.petName, 'Bolota');
    expect(store.petSkinPreference, 'classic');
    expect(find.text('Bolota'), findsOneWidget);
  });

  testWidgets('nome vazio mostra erro e não fecha a janela', (tester) async {
    final store = store0();
    addTearDown(store.dispose);
    await pump(tester, store);

    await tester.tap(find.byTooltip('Personalizar pet'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('pet-name')), '   ');
    await tester.tap(find.byKey(const Key('pet-save')));
    await tester.pumpAndSettle();

    expect(find.text('Use um nome de 1 a 24 letras.'), findsOneWidget);
    expect(store.petName, 'Cofrinho');
  });
}
