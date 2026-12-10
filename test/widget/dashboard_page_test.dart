import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organiza/application/organiza_store.dart';
import 'package:organiza/domain/models.dart';
import 'package:organiza/presentation/dashboard_page.dart';
import 'package:organiza/presentation/pet_card.dart';
import 'package:organiza/presentation/organiza_theme.dart';

void main() {
  testWidgets('dashboard vazio convida a criar conta e lançamento',
      (tester) async {
    final store = _store();
    addTearDown(store.dispose);
    await _pumpDashboard(tester, store);

    expect(find.text('Comece pelo básico'), findsOneWidget);
    expect(find.text('Criar primeira conta'), findsOneWidget);
    expect(find.text('Registrar primeiro lançamento'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('visão geral mostra só o mês atual, sem trocar de mês',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = _store();
    addTearDown(store.dispose);
    await _pumpDashboard(tester, store);

    expect(find.text('Setembro de 2026'), findsOneWidget);
    expect(find.text('Mês atual'), findsOneWidget);
    expect(find.byTooltip('Mês anterior'), findsNothing);
    expect(find.byTooltip('Próximo mês'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('valores de despesas recentes usam a cor de erro',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = _store();
    addTearDown(store.dispose);
    store.addAccount('Conta principal', 100000);
    store.addTransaction(
      accountId: store.accounts.single.id,
      type: TransactionType.expense,
      amountInCents: 2500,
      description: 'Compra teste',
      occurredOn: DateTime(2026, 9, 28),
    );
    await _pumpDashboard(tester, store);
    await tester.scrollUntilVisible(
      find.text(r'−R$ 25,00'),
      180,
      scrollable: find.byType(Scrollable).first,
    );

    final value = tester.widget<Text>(find.text(r'−R$ 25,00'));
    expect(value.style?.color, OrganizaTheme.dark().colorScheme.error);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dashboard cheio mostra apenas o resumo essencial do mês',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = _store();
    addTearDown(store.dispose);
    store.addAccount('Conta principal', 500000);
    final accountId = store.accounts.single.id;
    store.addCreditCard(
      name: 'Cartão principal',
      brand: CardBrand.mastercard,
      lastFour: '1234',
      limitInCents: 300000,
      closingDay: 5,
      dueDay: 10,
      colorValue: 0,
    );
    store.addCardPurchase(
      cardId: store.creditCards.single.id,
      description: 'Mercado no cartão',
      amountInCents: 8500,
      installments: 1,
    );
    store.addSubscription(
      name: 'Internet',
      amountInCents: 4990,
      billingDay: 2,
      category: 'Contas e serviços',
    );
    store.addBudget(
      category: 'Mercado',
      limitInCents: 100000,
      period: DateTime(2026, 9),
    );
    for (var index = 1; index <= 7; index++) {
      store.addTransaction(
        accountId: accountId,
        type: TransactionType.expense,
        amountInCents: 1000,
        description: 'Despesa $index',
        category: 'Mercado',
        occurredOn: DateTime(2026, 9, 29 - index),
      );
    }
    for (var index = 1; index <= 7; index++) {
      store.addTransaction(
        accountId: accountId,
        type: TransactionType.income,
        amountInCents: 5000,
        description: 'Entrada $index',
        occurredOn: DateTime(2026, 9, 29 - index),
      );
    }
    store.addTransaction(
      accountId: accountId,
      type: TransactionType.expense,
      amountInCents: 3000,
      description: 'Conta atrasada',
      occurredOn: DateTime(2026, 9, 20),
    );
    store.setTransactionSettled(
      store.transactions
          .firstWhere((item) => item.description == 'Conta atrasada')
          .id,
      false,
    );

    await _pumpDashboard(tester, store);

    expect(find.text('Disponível no mês'), findsOneWidget);
    expect(find.text('Mês atual'), findsOneWidget);
    expect(find.textContaining('1 conta atrasada'), findsOneWidget);
    for (final label in [
      'Próxima fatura',
      'Próxima assinatura',
      'Orçamento do mês',
    ]) {
      await tester.scrollUntilVisible(
        find.text(label),
        260,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text(r'R$ 85,00'), findsOneWidget);
    expect(find.text(r'R$ 49,90'), findsOneWidget);
    expect(find.text(r'Restam R$ 930,00'), findsOneWidget);

    for (final label in [
      'Extrato do mês',
      'Ver relatório mensal completo',
    ]) {
      await tester.scrollUntilVisible(
        find.text(label),
        260,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('Despesa 6'), findsNothing);
    expect(find.text('Entrada 6'), findsNothing);
    expect(find.text('Movimento do mês'), findsNothing);
    expect(find.text('Últimos 6 meses'), findsNothing);
    expect(find.byTooltip('Nova transação'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ocultar valores esconde todos os valores monetários do painel',
      (tester) async {
    final store = _store();
    addTearDown(store.dispose);
    store.addAccount('Conta principal', 100000);
    store.addTransaction(
      accountId: store.accounts.single.id,
      type: TransactionType.expense,
      amountInCents: 2500,
      description: 'Café',
    );

    await _pumpDashboard(tester, store, hideValues: true);

    expect(find.text('••••••'), findsWidgets);
    expect(find.text(r'R$ 1.000,00'), findsNothing);
    expect(find.text(r'R$ 25,00'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dashboard não estoura com fonte em 200%', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.binding.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(
        tester.binding.platformDispatcher.clearTextScaleFactorTestValue);

    final store = _store();
    addTearDown(store.dispose);
    store.addAccount('Conta principal', 100000);
    await _pumpDashboard(tester, store);

    expect(tester.takeException(), isNull);
  });

  testWidgets('desktop usa ações de banco, extrato e contas lado a lado',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = _store();
    addTearDown(store.dispose);
    store.addAccount('Conta principal', 100000);
    store.addTransaction(
      accountId: store.accounts.single.id,
      type: TransactionType.expense,
      amountInCents: 2500,
      description: 'Mercado',
    );
    store.addTransaction(
      accountId: store.accounts.single.id,
      type: TransactionType.income,
      amountInCents: 50000,
      description: 'Salário',
    );
    await _pumpDashboard(tester, store);

    expect(find.byKey(const ValueKey('desktop-action-Nova despesa')),
        findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);
    expect(find.byKey(const Key('desktop-quick-actions')), findsOneWidget);
    expect(find.byKey(const Key('desktop-month-summary')), findsOneWidget);
    expect(find.text('Movimento do mês'), findsOneWidget);
    expect(find.text('+R\$ 500,00'), findsWidgets);
    expect(find.text('-R\$ 25,00'), findsOneWidget);
    expect(find.text('+R\$ 475,00'), findsOneWidget);
    for (final label in const [
      'Nova despesa',
      'Nova receita',
      'Transferir',
      'Cartões',
    ]) {
      final labelRect = tester.getRect(find.text(label));
      final actionRect = tester.getRect(
        find.byKey(ValueKey('desktop-action-$label')),
      );
      expect(labelRect.height, greaterThanOrEqualTo(14), reason: label);
      expect(actionRect.contains(labelRect.bottomLeft), isTrue, reason: label);
      expect(actionRect.contains(labelRect.bottomRight), isTrue, reason: label);
      expect(actionRect.height, greaterThanOrEqualTo(48), reason: label);
    }
    await tester.drag(
      find.byType(Scrollable).first,
      const Offset(0, -700),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('desktop-account-overview')), findsOneWidget);
    expect(find.text('Suas contas'), findsOneWidget);
    expect(find.byKey(const Key('dashboard-statement')), findsOneWidget);
    expect(find.text('Mercado'), findsWidgets);
    expect(find.text('Salário'), findsWidgets);
    final statementRect = tester.getRect(find.text('Extrato do mês'));
    final accountsRect = tester.getRect(find.text('Suas contas'));
    expect(statementRect.left, lessThan(accountsRect.left));
    // O extrato continua a coluna da esquerda logo abaixo do mascote, sem
    // esperar a coluna da direita (mais alta) terminar.
    final petBottom = tester.getRect(find.byType(PetCard)).bottom;
    expect(statementRect.top - petBottom, inInclusiveRange(0, 80));
    expect(tester.takeException(), isNull);
  });

  testWidgets('dashboard desktop não estoura com fonte em 200%',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    tester.binding.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(
      tester.binding.platformDispatcher.clearTextScaleFactorTestValue,
    );

    final store = _store();
    addTearDown(store.dispose);
    store.addAccount('Conta principal', 100000);
    await _pumpDashboard(tester, store);

    expect(find.byKey(const ValueKey('desktop-action-Nova despesa')),
        findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('desktop-quick-actions')),
      320,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const Key('desktop-quick-actions')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('resumo e contas do desktop respeitam valores ocultos',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = _store();
    addTearDown(store.dispose);
    store.addAccount('Conta principal', 100000);
    store.addTransaction(
      accountId: store.accounts.single.id,
      type: TransactionType.expense,
      amountInCents: 2500,
      description: 'Mercado',
    );
    await _pumpDashboard(tester, store, hideValues: true);

    expect(find.byKey(const Key('desktop-month-summary')), findsOneWidget);
    expect(find.text('••••••'), findsWidgets);
    expect(find.text(r'R$ 1.000,00'), findsNothing);
    expect(find.text('-R\$ 25,00'), findsNothing);
    await tester.scrollUntilVisible(
      find.byKey(const Key('desktop-account-overview')),
      280,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text(r'R$ 975,00'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('golden compacto do dashboard', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = _store();
    addTearDown(store.dispose);
    store.addAccount('Conta principal', 100000);
    await _pumpDashboard(tester, store);
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/dashboard_compact.png'),
    );
  });

  testWidgets('card Aura usa cores frias no positivo e quentes no negativo',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = _store();
    addTearDown(store.dispose);
    store.saveHeroStylePreference('aura');
    store.addAccount('Conta principal', 100000);
    await _pumpDashboard(tester, store);
    expect(find.byKey(const Key('hero-aura-cool')), findsOneWidget);
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/dashboard_aura.png'),
    );

    store.addTransaction(
      accountId: store.accounts.single.id,
      type: TransactionType.expense,
      amountInCents: 300000,
      description: 'Aluguel',
      occurredOn: DateTime(2026, 9, 10),
    );
    await _pumpDashboard(tester, store);
    expect(find.byKey(const Key('hero-aura-warm')), findsOneWidget);
  });

  testWidgets('golden expandido do dashboard', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = _store();
    addTearDown(store.dispose);
    store.addAccount('Conta principal', 100000);
    await _pumpDashboard(tester, store);
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/dashboard_expanded.png'),
    );
  });

  testWidgets('card de saldo segue o estilo escolhido', (tester) async {
    final store = _store();
    addTearDown(store.dispose);
    store.addAccount('Conta principal', 100000);
    await _pumpDashboard(tester, store);
    expect(store.heroStylePreference, 'minimal');
    expect(find.byKey(const Key('hero-minimal')), findsOneWidget);

    store.saveHeroStylePreference('solid');
    await _pumpDashboard(tester, store);
    expect(find.byKey(const Key('hero-solid')), findsOneWidget);
    expect(() => store.saveHeroStylePreference('x'), throwsArgumentError);
  });

  testWidgets('lápis no card abre a personalização e troca o estilo',
      (tester) async {
    final store = _store();
    addTearDown(store.dispose);
    store.addAccount('Conta principal', 100000);
    await _pumpDashboard(tester, store);

    await tester.tap(find.byKey(const Key('hero-customize')));
    await tester.pumpAndSettle();
    expect(find.text('Personalizar card'), findsWidgets);
    await tester.tap(find.byKey(const ValueKey('hero-style-solid')));
    await tester.pumpAndSettle();
    expect(store.heroStylePreference, 'solid');
    await tester.tap(find.byKey(const Key('hero-style-done')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('hero-solid')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('carteira de cartões troca o cartão selecionado ao tocar',
      (tester) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = _store();
    addTearDown(store.dispose);
    store.addAccount('Conta principal', 100000);
    for (final (name, lastFour, limit) in [
      ('Cartão azul', '1111', 100000),
      ('Cartão roxo', '2222', 250000),
    ]) {
      store.addCreditCard(
        name: name,
        brand: CardBrand.visa,
        lastFour: lastFour,
        limitInCents: limit,
        closingDay: 5,
        dueDay: 10,
        colorValue: 0,
      );
    }
    await _pumpDashboard(tester, store);

    final wallet = find.byKey(const Key('card-wallet'));
    await tester.scrollUntilVisible(wallet, 200);
    await tester.pumpAndSettle();
    expect(find.text('R\$ 1.000,00'), findsWidgets);
    final before = tester.getTopLeft(find.byKey(const Key('wallet-card-1')));
    // Só a faixa de cima do cartão de trás aparece; toca nela.
    final back = tester.getRect(find.byKey(const Key('wallet-card-1')));
    await tester.tapAt(Offset(back.center.dx, back.top + 10));
    await tester.pumpAndSettle();
    final after = tester.getTopLeft(find.byKey(const Key('wallet-card-1')));
    // O cartão tocado vem para a frente, que fica mais abaixo na pilha.
    expect(after.dy, greaterThan(before.dy));
    expect(find.text('R\$ 2.500,00'), findsWidgets);
    // Relógio em 29/09 e vencimento no dia 10: próximo vencimento 10/10.
    expect(
      find.descendant(
        of: find.byKey(const Key('card-due-chip')),
        matching: find.text('Vence 10/10'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  test('card sólido mantém texto branco legível em qualquer cor', () {
    for (final accent in OrganizaTheme.accentColors.values) {
      final color = solidHeroColor(accent);
      final contrast = 1.05 / (color.computeLuminance() + .05);
      expect(contrast, greaterThanOrEqualTo(4.5), reason: '$accent');
    }
    expect(solidHeroColor(const Color(0xFFFF8A00)).computeLuminance(),
        lessThan(const Color(0xFFFF8A00).computeLuminance()));
  });
}

OrganizaStore _store() => OrganizaStore.inMemory(
      clock: Clock.fixed(DateTime(2026, 9, 29, 12)),
    );

Future<void> _pumpDashboard(
  WidgetTester tester,
  OrganizaStore store, {
  bool hideValues = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: OrganizaTheme.dark(),
      home: Scaffold(
        body: DashboardPage(
          store: store,
          hideValues: hideValues,
          onNewTransaction: () {},
          onOpenCards: () {},
          onOpenTransactions: () {},
          onOpenGoals: () {},
          onOpenReports: () {},
          onNewAccount: () {},
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
