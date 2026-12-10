import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organiza/domain/models.dart';
import 'package:organiza/presentation/dialogs.dart';
import 'package:organiza/presentation/icon_gallery.dart';
import 'package:organiza/presentation/organiza_theme.dart';
import 'package:organiza/presentation/subscription_platform_mark.dart';
import 'package:simple_icons/simple_icons.dart';

void main() {
  testWidgets('assinaturas mostram o logotipo real da plataforma',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: Row(children: [
          SubscriptionPlatformMark(name: 'Netflix Premium', category: 'Lazer'),
          SubscriptionPlatformMark(
              name: 'Minha música', category: 'Lazer', iconKey: 'spotify'),
          SubscriptionPlatformMark(name: 'Disney+', category: 'Lazer'),
          SubscriptionPlatformMark(name: 'Serviço próprio', category: 'Outros'),
          SubscriptionPlatformMark(
              name: 'Academia', category: 'Saúde', iconKey: 'fitness'),
        ]),
      ),
    ));
    expect(find.byIcon(SimpleIcons.netflix), findsOneWidget);
    expect(find.byIcon(SimpleIcons.spotify), findsOneWidget);
    expect(find.text('D+'), findsOneWidget, reason: 'sem logo no pacote');
    expect(find.byIcon(Icons.autorenew_rounded), findsOneWidget);
    expect(find.byIcon(Icons.fitness_center_outlined), findsOneWidget);
  });

  test('catálogo tem ids únicos e reconhece nomes antigos', () {
    final ids = subscriptionPlatforms.map((item) => item.id).toList();
    expect(ids.toSet().length, ids.length);
    expect(platformForName('HBO Max')?.id, 'max');
    expect(platformForName('amazon prime video')?.id, 'primevideo');
    expect(platformForName('Padaria'), isNull);
    for (final item in subscriptionPlatforms) {
      expect(item.logo != null || item.label.isNotEmpty, isTrue,
          reason: item.id);
    }
  });

  testWidgets('escolher a plataforma preenche nome, categoria e ícone',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SubscriptionInput? result;
    await tester.pumpWidget(MaterialApp(
      theme: OrganizaTheme.dark(),
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async => result = await showDialog<SubscriptionInput>(
              context: context,
              builder: (_) => SubscriptionDialog(
                categories: const ['Lazer', 'Contas e serviços', 'Outros'],
                pickImage: () async => 'C:/privado/icone.png',
              ),
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'icloud');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('platform-icloud')));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'iCloud+'), findsOneWidget);
    expect(find.text('Contas e serviços'), findsWidgets);

    await tester.enterText(
        find.widgetWithText(TextField, 'Valor mensal (R\$)'), '5,90');
    await tester.tap(find.text('Salvar assinatura'));
    await tester.pumpAndSettle();
    expect(result?.name, 'iCloud+');
    expect(result?.iconKey, 'icloud');
    expect(result?.category, 'Contas e serviços');
    expect(result?.customIconPath, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('imagem própria substitui o logotipo', (tester) async {
    tester.view.physicalSize = const Size(1200, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SubscriptionInput? result;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async => result = await showDialog<SubscriptionInput>(
              context: context,
              builder: (_) => SubscriptionDialog(
                categories: const ['Lazer'],
                subscription: Subscription(
                  id: 's',
                  name: 'Netflix',
                  amountInCents: 5590,
                  billingDay: 5,
                  category: 'Lazer',
                  createdAt: DateTime(2026),
                  iconKey: 'netflix',
                ),
                pickImage: () async => 'C:/privado/icone.png',
              ),
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Escolher ícone ou imagem própria'));
    await tester.pumpAndSettle();
    expect(find.byType(IconPickerDialog), findsOneWidget);
    await tester.tap(find.text('Imagem própria'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar assinatura'));
    await tester.pumpAndSettle();
    expect(result?.customIconPath, 'C:/privado/icone.png');
    expect(result?.iconKey, isNull);
  });
}
