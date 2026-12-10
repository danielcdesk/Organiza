import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organiza/application/organiza_store.dart';
import 'package:organiza/presentation/organiza_theme.dart';
import 'package:organiza/presentation/subscriptions_page.dart';

void main() {
  testWidgets('assinaturas mostram custo anual e quem cobra primeiro',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final fixed = Clock.fixed(DateTime(2026, 9, 10, 12));
    final store = OrganizaStore.inMemory(clock: fixed);
    addTearDown(store.dispose);
    store.addSubscription(
      name: 'Academia',
      amountInCents: 10000,
      billingDay: 25,
      category: 'Saúde',
    );
    store.addSubscription(
      name: 'Streaming',
      amountInCents: 5000,
      billingDay: 12,
      category: 'Lazer',
    );

    await withClock(fixed, () async {
      await tester.pumpWidget(MaterialApp(
        theme: OrganizaTheme.dark(),
        home: Scaffold(
          body: SubscriptionsPage(
            store: store,
            hideValues: false,
            onAdd: () {},
            onDelete: (_) {},
            onEdit: (_) {},
            onActiveChanged: (_, __) {},
          ),
        ),
      ));
      await tester.pumpAndSettle();
    });

    final yearly = find.byKey(const Key('subscriptions-yearly'));
    expect(find.descendant(of: yearly, matching: find.text('R\$ 1.800,00')),
        findsOneWidget);
    final next = find.byKey(const Key('subscriptions-next'));
    expect(find.descendant(of: next, matching: find.text('12/09')),
        findsOneWidget);
    expect(
        find.descendant(of: next, matching: find.text('Streaming · R\$ 50,00')),
        findsOneWidget);
    expect(find.textContaining('+R\$'), findsNothing);
    expect(find.textContaining('R\$ 1.200,00 por ano'), findsOneWidget);

    // A que cobra primeiro aparece primeiro na lista.
    expect(tester.getTopLeft(find.text('Streaming')).dy,
        lessThan(tester.getTopLeft(find.text('Academia')).dy));
  });
}
