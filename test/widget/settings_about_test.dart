import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organiza/core/app_constants.dart';
import 'package:organiza/presentation/basic_pages.dart';
import 'package:organiza/presentation/organiza_theme.dart';

void main() {
  testWidgets('configurações mostram versão, privacidade e licenças',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var privacyOpened = false;
    await tester.pumpWidget(MaterialApp(
      theme: OrganizaTheme.dark(),
      home: Scaffold(
        body: SettingsPage(
          onThemeChanged: (_) {},
          quickPages: const [0, 1, 2, 3],
          onQuickPagesChanged: (_) {},
          profileName: '',
          profileIncomeInCents: 0,
          onEditProfile: () {},
          onExportBackup: () async {},
          onRestoreBackup: () async {},
          onShowPrivacyPolicy: () => privacyOpened = true,
        ),
      ),
    ));

    expect(find.text('Sobre o Organiza'), findsOneWidget);
    expect(find.text(AppConstants.appVersion), findsOneWidget);
    expect(find.text('Licenças de terceiros'), findsOneWidget);

    await tester.tap(find.text('Política de privacidade'));
    expect(privacyOpened, isTrue);
    expect(tester.takeException(), isNull);
  });
}
