import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organiza/presentation/basic_pages.dart';
import 'package:organiza/presentation/reset_data_dialog.dart';

void main() {
  Future<void> pumpSettings(
      WidgetTester tester, Future<void> Function() onReset,
      {double width = 1280}) async {
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SettingsPage(
          onThemeChanged: (_) {},
          quickPages: const [0, 1, 6, 8],
          onQuickPagesChanged: (_) {},
          profileName: 'Ana',
          profileIncomeInCents: 0,
          onEditProfile: () {},
          onExportBackup: () async {},
          onRestoreBackup: () async {},
          onResetFinancialData: onReset,
        ),
      ),
    ));
  }

  testWidgets('configurações mostram a zona de perigo com o botão de apagar',
      (tester) async {
    var called = false;
    await pumpSettings(tester, () async => called = true);
    final button = find.byKey(const ValueKey('reset-financial-data'));
    await tester.scrollUntilVisible(button, 300,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    expect(find.text('Zona de perigo'), findsOneWidget);
    await tester.tap(button);
    expect(called, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('diálogo só libera com APAGAR e senha válida', (tester) async {
    String? result = 'não respondeu';
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async =>
                result = await showResetFinancialDataDialog(context),
            child: const Text('abrir'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    expect(find.text('Apagar dados financeiros?'), findsOneWidget);
    expect(find.textContaining('Seu perfil, o pet'), findsOneWidget);

    FilledButton confirmButton() => tester
        .widget<FilledButton>(find.byKey(const ValueKey('reset-confirm')));
    expect(confirmButton().onPressed, isNull);

    await tester.enterText(
        find.byKey(const ValueKey('reset-confirm-word')), 'apagar');
    await tester.enterText(
        find.byKey(const ValueKey('reset-password')), 'segredo123');
    await tester.enterText(
        find.byKey(const ValueKey('reset-password-confirm')), 'segredo123');
    await tester.pump();
    // Precisa ser exatamente APAGAR, em maiúsculas.
    expect(confirmButton().onPressed, isNull);

    await tester.enterText(
        find.byKey(const ValueKey('reset-confirm-word')), 'APAGAR');
    await tester.enterText(
        find.byKey(const ValueKey('reset-password-confirm')), 'outra-senha');
    await tester.pump();
    expect(confirmButton().onPressed, isNull);

    await tester.enterText(
        find.byKey(const ValueKey('reset-password')), 'curta');
    await tester.enterText(
        find.byKey(const ValueKey('reset-password-confirm')), 'curta');
    await tester.pump();
    expect(confirmButton().onPressed, isNull);

    await tester.enterText(
        find.byKey(const ValueKey('reset-password')), 'segredo123');
    await tester.enterText(
        find.byKey(const ValueKey('reset-password-confirm')), 'segredo123');
    await tester.pump();
    expect(confirmButton().onPressed, isNotNull);

    await tester.tap(find.byKey(const ValueKey('reset-confirm')));
    await tester.pumpAndSettle();
    expect(result, 'segredo123');
  });

  testWidgets('cancelar não apaga nada', (tester) async {
    String? result = 'não respondeu';
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async =>
                result = await showResetFinancialDataDialog(context),
            child: const Text('abrir'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(result, isNull);
  });

  testWidgets('diálogo cabe em celular com texto grande', (tester) async {
    tester.view.physicalSize = const Size(390, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: const TextScaler.linear(2)),
        child: child!,
      ),
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => showResetFinancialDataDialog(context),
            child: const Text('abrir'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
