import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organiza/presentation/basic_pages.dart';
import 'package:organiza/presentation/organiza_theme.dart';

void main() {
  testWidgets('Aparência mostra miniaturas dos temas e troca para Dourado',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    String? chosen;
    await tester.pumpWidget(MaterialApp(
      theme: OrganizaTheme.dark(),
      home: Scaffold(
        body: SettingsPage(
          themePreference: 'dark',
          onThemeChanged: (value) => chosen = value,
          quickPages: const [0, 1, 2, 3],
          onQuickPagesChanged: (_) {},
          profileName: '',
          profileIncomeInCents: 0,
          onEditProfile: () {},
          onExportBackup: () async {},
          onRestoreBackup: () async {},
          onShowPrivacyPolicy: () {},
        ),
      ),
    ));

    for (final id in const ['dark', 'light', 'gold', 'twilight', 'system']) {
      expect(find.byKey(ValueKey('theme-option-$id')), findsOneWidget);
    }
    final dark = tester.widget<ThemePreviewOption>(
        find.byKey(const ValueKey('theme-option-dark')));
    expect(dark.selected, isTrue);

    await tester.ensureVisible(find.byKey(const ValueKey('theme-option-gold')));
    await tester.tap(find.byKey(const ValueKey('theme-option-gold')));
    expect(chosen, 'gold');
    expect(tester.takeException(), isNull);
  });

  test('preferência de tema converte para modo e tema certos', () {
    final (darkMode, _, _) = OrganizaTheme.themeFor('dark', 'organiza');
    expect(darkMode, ThemeMode.dark);
    final (goldMode, goldTheme, _) = OrganizaTheme.themeFor('gold', 'blue');
    expect(goldMode, ThemeMode.light);
    expect(goldTheme.scaffoldBackgroundColor, OrganizaPalette.gold.background);
    final (twilightMode, _, twilightTheme) =
        OrganizaTheme.themeFor('twilight', 'organiza');
    expect(twilightMode, ThemeMode.dark);
    expect(twilightTheme.scaffoldBackgroundColor,
        OrganizaPalette.twilight.background);
    final (fallback, _, _) = OrganizaTheme.themeFor('???', 'organiza');
    expect(fallback, ThemeMode.dark);
  });
}
