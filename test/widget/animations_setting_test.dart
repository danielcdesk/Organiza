import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organiza/application/organiza_store.dart';
import 'package:organiza/presentation/basic_pages.dart';
import 'package:organiza/presentation/organiza_app.dart';

void main() {
  testWidgets('desligar animações vale para o app inteiro e fica salvo',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = OrganizaStore.inMemory();
    addTearDown(store.dispose);
    store.saveProfile(name: 'Pessoa', incomeInCents: 100000);
    expect(store.animationsEnabled, isTrue);

    await tester.pumpWidget(OrganizaApp(store: store));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Configurações').first);
    await tester.pumpAndSettle();

    final settings = find.byType(SettingsPage);
    expect(MediaQuery.disableAnimationsOf(tester.element(settings)), isFalse);

    final toggle = find.byKey(const ValueKey('animations-toggle'));
    await tester.scrollUntilVisible(toggle, 300,
        scrollable: find
            .descendant(of: settings, matching: find.byType(Scrollable))
            .first);
    await tester.tap(toggle);
    await tester.pumpAndSettle();

    expect(store.animationsEnabled, isFalse);
    expect(MediaQuery.disableAnimationsOf(tester.element(settings)), isTrue);
  });
}
