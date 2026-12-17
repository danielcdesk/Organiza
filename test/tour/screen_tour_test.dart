// Tour visual: abre o app completo com dados de exemplo e salva uma imagem
// de cada tela em test/tour/screens/. Não roda na suíte normal.
//
//   flutter test test/tour --dart-define=ORGANIZA_TOUR=true --update-goldens
//
// Usa as fontes do Windows para que as imagens fiquem legíveis.
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organiza/application/organiza_store.dart';
import 'package:organiza/domain/models.dart';
import 'package:organiza/presentation/organiza_app.dart';

const _enabled = bool.fromEnvironment('ORGANIZA_TOUR');
final _tourNow = DateTime(2026, 12, 10, 9);

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final file in paths) {
    final f = File(file);
    if (!f.existsSync()) continue;
    final bytes = f.readAsBytesSync();
    loader
        .addFont(Future.value(ByteData.view(Uint8List.fromList(bytes).buffer)));
  }
  await loader.load();
}

Future<void> _loadFonts() async {
  const win = r'C:\Windows\Fonts';
  final segoe = [
    '$win\\segoeui.ttf',
    '$win\\seguisb.ttf',
    '$win\\segoeuib.ttf',
    '$win\\seguibl.ttf',
    '$win\\segoeuisl.ttf',
  ];
  await _loadFont('Segoe UI Variable', segoe);
  await _loadFont('Segoe UI', segoe);
  // Botões sem família explícita usam a fonte padrão dos testes.
  await _loadFont('Roboto', segoe);
  final flutterRoot =
      Platform.environment['FLUTTER_ROOT'] ?? r'C:\tools\flutter';
  await _loadFont('MaterialIcons', [
    '$flutterRoot\\bin\\cache\\artifacts\\material_fonts\\materialicons-regular.otf'
  ]);
  // Logotipos das assinaturas (pacote simple_icons).
  final pubCache = Platform.environment['PUB_CACHE'] ??
      '${Platform.environment['LOCALAPPDATA']}\\Pub\\Cache';
  final hosted = Directory('$pubCache\\hosted\\pub.dev');
  final simpleIcons = hosted.existsSync()
      ? hosted
          .listSync()
          .whereType<Directory>()
          .where((dir) => dir.path.contains('simple_icons-'))
          .map((dir) => '${dir.path}\\fonts\\SimpleIcons.ttf')
          .toList()
      : <String>[];
  await _loadFont('packages/simple_icons/SimpleIcons', simpleIcons);
}

OrganizaStore _seededStore() {
  final store = OrganizaStore.inMemory(clock: Clock.fixed(_tourNow));
  store.saveProfile(name: 'Marina Souza', incomeInCents: 650000);
  store.addAccount('Conta principal', 485000,
      institution: AccountInstitution.nubank);
  store.addAccount('Reserva', 1200000,
      institution: AccountInstitution.inter, kind: AccountKind.investment);
  final main = store.accounts.first.id;
  final reserve = store.accounts.last.id;
  void tx(TransactionType type, int cents, String desc, String cat, int day,
          {TransactionScheduleType schedule = TransactionScheduleType.single,
          int repeat = 1}) =>
      store.addTransaction(
        accountId: main,
        type: type,
        amountInCents: cents,
        description: desc,
        category: cat,
        occurredOn: DateTime(2026, 12, day),
        scheduleType: schedule,
        repeatCount: repeat,
      );
  tx(TransactionType.income, 650000, 'Salário', 'Salário', 5);
  tx(TransactionType.expense, 180000, 'Aluguel', 'Moradia', 6);
  tx(TransactionType.expense, 48790, 'Supermercado', 'Alimentação', 7);
  tx(TransactionType.expense, 12990, 'Farmácia', 'Saúde', 8);
  tx(TransactionType.expense, 21500, 'Conta de luz', 'Moradia', 15);
  tx(TransactionType.expense, 8990, 'Internet', 'Moradia', 20);
  for (var m = 6; m <= 11; m++) {
    store.addTransaction(
        accountId: main,
        type: TransactionType.income,
        amountInCents: 620000,
        description: 'Salário',
        category: 'Salário',
        occurredOn: DateTime(2026, m, 5));
    store.addTransaction(
        accountId: main,
        type: TransactionType.expense,
        amountInCents: 380000 + m * 9000,
        description: 'Despesas do mês',
        category: 'Alimentação',
        occurredOn: DateTime(2026, m, 12));
  }
  store.addTransaction(
      accountId: main,
      type: TransactionType.transfer,
      destinationAccountId: reserve,
      amountInCents: 50000,
      description: 'Guardar na reserva',
      occurredOn: DateTime(2026, 12, 9));
  store.addCreditCard(
      name: 'Cartão principal',
      brand: CardBrand.mastercard,
      lastFour: '8421',
      limitInCents: 850000,
      closingDay: 18,
      dueDay: 25,
      colorValue: 0xFF2E5E4E);
  store.addCreditCard(
      name: 'Cartão viagens',
      brand: CardBrand.visa,
      lastFour: '3107',
      limitInCents: 400000,
      closingDay: 2,
      dueDay: 10,
      colorValue: 0xFF5B3FA8);
  store.addCardPurchase(
      cardId: store.creditCards.first.id,
      description: 'Notebook',
      amountInCents: 420000,
      installments: 10);
  store.addCardPurchase(
      cardId: store.creditCards.first.id,
      description: 'Restaurante',
      amountInCents: 15890,
      installments: 1);
  store.addSubscription(
      name: 'Netflix', amountInCents: 5590, billingDay: 12, category: 'Lazer');
  store.addSubscription(
      name: 'Spotify', amountInCents: 2190, billingDay: 20, category: 'Lazer');
  store.addBudget(category: 'Alimentação', limitInCents: 90000);
  store.addBudget(category: 'Moradia', limitInCents: 230000);
  store.addFinancialGoal(
      name: 'Viagem de férias',
      targetInCents: 1500000,
      initialSavedInCents: 420000,
      deadline: DateTime(2027, 7, 1));
  store.addInvestment(
    name: 'Tesouro Selic',
    type: InvestmentType.fixedIncome,
    investedAmountInCents: 800000,
    currentValueInCents: 846000,
    fixedIncomeType: FixedIncomeType.savings,
    quotedRateBasisPoints: 85,
    quotedRatePeriod: InvestmentRatePeriod.monthly,
  );
  store.addTask('Revisar orçamento de dezembro');
  store.addShoppingItem(
    name: 'Fones de ouvido',
    quantity: 1,
    estimatedUnitPriceInCents: 25000,
    priority: ShoppingPriority.normal,
  );
  return store;
}

void main() {
  const pages = [
    'Visão geral',
    'Finanças',
    'Contas',
    'Cartões',
    'Investimentos',
    'Organização',
    'Metas',
    'Relatórios',
    'Assinaturas',
    'Lista de desejos',
    'Calculadoras',
    'Configurações',
  ];

  for (final theme in ['light', 'dark', 'gold', 'twilight']) {
    testWidgets(
        'tour de telas ($theme)',
        (tester) => withClock(Clock.fixed(_tourNow), () async {
              await _loadFonts();
              tester.view.physicalSize = const Size(1440, 900);
              tester.view.devicePixelRatio = 1;
              addTearDown(tester.view.resetPhysicalSize);
              addTearDown(tester.view.resetDevicePixelRatio);

              final store = _seededStore()..saveThemePreference(theme);
              addTearDown(store.dispose);
              await tester.pumpWidget(OrganizaApp(store: store));
              await tester.pumpAndSettle();

              final problems = <String>[];
              var current = 'inicial';
              final previousHandler = FlutterError.onError;
              FlutterError.onError = (details) => problems.add(
                  '[$current] ${details.exceptionAsString()}\n${details.toString().split('\n').where((l) => l.contains('lib/presentation') || l.contains('error-causing') || l.contains('creator')).take(6).join('\n')}');
              addTearDown(() => FlutterError.onError = previousHandler);

              for (var i = 0; i < pages.length; i++) {
                final label = pages[i];
                current = label;
                final target = find.text(label);
                if (i > 0 && target.evaluate().isNotEmpty) {
                  await tester.tap(target.first, warnIfMissed: false);
                  await tester.pumpAndSettle();
                }
                final slug = label
                    .toLowerCase()
                    .replaceAll(RegExp('[áàã]'), 'a')
                    .replaceAll(RegExp('[éê]'), 'e')
                    .replaceAll(RegExp('[íî]'), 'i')
                    .replaceAll(RegExp('[óôõ]'), 'o')
                    .replaceAll('ç', 'c')
                    .replaceAll(' ', '-');
                final prefix =
                    'screens/$theme-${i.toString().padLeft(2, '0')}-$slug';
                await expectLater(
                    find.byType(OrganizaApp), matchesGoldenFile('$prefix.png'));
                // Rola a página para capturar o conteúdo abaixo da dobra.
                for (var part = 1; part <= 2; part++) {
                  final pointer = TestPointer(1, PointerDeviceKind.mouse);
                  await tester.sendEventToBinding(
                      pointer.hover(const Offset(840, 600)));
                  await tester
                      .sendEventToBinding(pointer.scroll(const Offset(0, 700)));
                  await tester.pumpAndSettle();
                  await expectLater(find.byType(OrganizaApp),
                      matchesGoldenFile('$prefix-parte$part.png'));
                }
              }
              for (final p in problems) {
                // ignore: avoid_print
                print('PROBLEMA $p\n');
              }
              expect(problems, isEmpty, reason: problems.join('\n\n'));
            }),
        skip: !_enabled);
  }
}
