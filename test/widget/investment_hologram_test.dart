import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organiza/application/organiza_store.dart';
import 'package:organiza/domain/models.dart';
import 'package:organiza/presentation/investments_page.dart';
import 'package:organiza/presentation/organiza_theme.dart';

void main() {
  testWidgets('holograma troca de forma e guarda a escolha', (tester) async {
    tester.view.physicalSize = const Size(1280, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = OrganizaStore.inMemory();
    addTearDown(store.dispose);
    for (final (name, type, invested, current) in [
      ('Tesouro Selic', InvestmentType.fixedIncome, 800000, 846000),
      ('Ações BR', InvestmentType.stock, 300000, 276000),
      ('Fundo imobiliário', InvestmentType.fund, 200000, 231000),
      ('Bitcoin', InvestmentType.crypto, 100000, 158000),
    ]) {
      store.addInvestment(
        name: name,
        type: type,
        investedAmountInCents: invested,
        currentValueInCents: current,
      );
    }

    await tester.pumpWidget(AnimatedBuilder(
      animation: store,
      builder: (context, _) => MaterialApp(
        theme: OrganizaTheme.dark(),
        home: Scaffold(
          body: InvestmentsPage(
            store: store,
            hideValues: false,
            onAdd: () {},
            onEdit: (_) {},
            onDelete: (_) {},
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    final hologram = find.byKey(const Key('investment-hologram'));
    expect(hologram, findsOneWidget);
    expect(store.investmentViewPreference, 'bubbles');
    await expectLater(hologram, matchesGoldenFile('goldens/holo_bubbles.png'));

    for (final (index, mode) in [(1, 'pins'), (2, 'waves')]) {
      await tester.tap(find.byKey(Key('expanded-tab-$index')).first);
      await tester.pumpAndSettle();
      expect(store.investmentViewPreference, mode);
      await expectLater(hologram, matchesGoldenFile('goldens/holo_$mode.png'));
    }

    // Arrastar gira sem quebrar.
    await tester.drag(hologram, const Offset(120, 0));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
