import 'package:flutter_test/flutter_test.dart';
import 'package:organiza/database/app_database.dart';
import 'package:organiza/domain/models.dart';

void main() {
  test('migração local preserva dados e habilita novos módulos', () {
    final database = AppDatabase.openInMemoryFromVersion1ForTest();
    addTearDown(database.close);
    final now = DateTime(2026, 9, 10);

    database.insertAccount(
      Account(
        id: 'account-1',
        name: 'Principal',
        openingBalanceInCents: 100000,
        createdAt: now,
      ),
    );
    database.insertCreditCard(
      CreditCard(
        id: 'card-1',
        name: 'Principal',
        brand: CardBrand.visa,
        lastFour: '4242',
        limitInCents: 500000,
        closingDay: 10,
        dueDay: 17,
        colorValue: 0xFF245943,
        createdAt: now,
      ),
    );
    database.insertTransaction(
      TransactionRecord(
        id: 'transaction-1',
        accountId: 'account-1',
        type: TransactionType.expense,
        amountInCents: 12000,
        description: 'Mercado',
        category: 'Alimentação',
        occurredOn: now,
        createdAt: now,
      ),
    );

    database.insertInvestment(
      InvestmentPosition(
        id: 'investment-1',
        name: 'Tesouro Selic',
        type: InvestmentType.fixedIncome,
        investedAmountInCents: 100000,
        currentValueInCents: 102500,
        createdAt: now,
      ),
    );
    database.insertBudget(Budget(
      id: 'budget-1',
      category: 'Alimentação',
      limitInCents: 50000,
      year: now.year,
      month: now.month,
      createdAt: now,
    ));
    database.insertFinancialGoal(FinancialGoal(
      id: 'goal-1',
      name: 'Reserva',
      targetInCents: 1000000,
      savedInCents: 250000,
      deadline: DateTime(2027, 12, 31),
      createdAt: now,
    ));

    expect(database.schemaVersion, 20);
    expect(database.loadAccounts().single.name, 'Principal');
    expect(
        database.loadAccounts().single.institution, AccountInstitution.generic);
    expect(database.loadCreditCards().single.lastFour, '4242');
    expect(database.loadInvestments().single.currentValueInCents, 102500);
    expect(database.loadInvestments().single.quotedRateBasisPoints, isNull);
    expect(database.loadTransactions().single.category, 'Alimentação');
    expect(database.loadBudgets().single.limitInCents, 50000);
    expect(database.loadTransactions().single.subcategory, 'Geral');
    expect(database.loadSalaryAllocation().essentialsPercent, 50);
    expect(database.loadFinancialGoals().single.savedInCents, 250000);
    expect(database.loadTransactions().single.scheduleType,
        TransactionScheduleType.single);
    expect(database.loadTransactions().single.isSettled, isTrue);
    expect(
      database
          .loadFinanceSubcategories()
          .any((item) => item.name == 'Cafeterias'),
      isTrue,
    );
    expect(database.loadShoppingItems(), isEmpty);
    expect(database.loadGoalCategories(), contains('Reserva'));
    expect(database.loadMobileQuickPages(), [0, 1, 6, 8]);
    expect(database.loadFinanceCategories().any((item) => item.name == 'Pets'),
        isTrue);
    expect(
      database.loadFinanceCategories().any((item) =>
          item.name == 'Assinaturas' && item.type == TransactionType.expense),
      isTrue,
    );

    database.updateInvestment(InvestmentPosition(
      id: 'investment-1',
      name: 'Poupança',
      type: InvestmentType.fixedIncome,
      investedAmountInCents: 100000,
      currentValueInCents: 103500,
      fixedIncomeType: FixedIncomeType.savings,
      quotedRateBasisPoints: 50,
      quotedRatePeriod: InvestmentRatePeriod.monthly,
      yieldPaymentDay: 10,
      createdAt: now,
    ));
    final updated = database.loadInvestments().single;
    expect(updated.name, 'Poupança');
    expect(updated.currentValueInCents, 103500);
    expect(updated.quotedRateBasisPoints, 50);
    expect(updated.quotedRatePeriod, InvestmentRatePeriod.monthly);
    expect(updated.yieldPaymentDay, 10);
  });

  test('migração 16 preserva compras existentes e cria controle de parcelas',
      () {
    final database = AppDatabase.openInMemoryFromVersion15ForTest();
    addTearDown(database.close);

    expect(database.schemaVersion, 20);
    expect(database.loadCardPurchases().single.description, 'Notebook');
    expect(database.loadCardPurchases().single.paidInstallments, isEmpty);
    database.setCardPurchaseInstallmentsPaid(
      'purchase-v15',
      {2},
      DateTime(2026, 10, 28),
    );
    expect(database.loadCardPurchases().single.paidInstallments, {2});
  });

  test('migração 17 cria pagamentos de fatura únicos por ciclo', () {
    final legacy = AppDatabase.openInMemoryFromVersion15ForTest();
    addTearDown(legacy.close);
    expect(legacy.schemaVersion, 20);
    expect(legacy.loadCardInvoicePayments(), isEmpty);

    final database = AppDatabase.openInMemory();
    addTearDown(database.close);
    database.insertAccount(Account(
      id: 'account-pay',
      name: 'Conta',
      openingBalanceInCents: 100000,
      createdAt: DateTime(2026, 10, 1),
    ));
    database.insertCreditCard(CreditCard(
      id: 'card-pay',
      name: 'Cartão',
      brand: CardBrand.visa,
      lastFour: '4242',
      limitInCents: 500000,
      closingDay: 10,
      dueDay: 17,
      colorValue: 0xFF245943,
      createdAt: DateTime(2026, 10, 1),
    ));
    final purchase = (cardId: 'card-pay');
    final payment = CardInvoicePayment(
      id: 'pay-1',
      cardId: purchase.cardId,
      cycleClosingOn: DateTime(2026, 10, 10),
      amountInCents: 5000,
      accountId: 'account-pay',
      transactionId: 'tx-1',
      paidOn: DateTime(2026, 10, 15),
      createdAt: DateTime(2026, 10, 15),
    );
    database.insertCardInvoicePayment(payment);
    final loaded = database.loadCardInvoicePayments().single;
    expect(loaded.cycleClosingOn, DateTime(2026, 10, 10));
    expect(loaded.amountInCents, 5000);
    expect(
      () => database.insertCardInvoicePayment(CardInvoicePayment(
        id: 'pay-2',
        cardId: purchase.cardId,
        cycleClosingOn: DateTime(2026, 10, 10),
        amountInCents: 5000,
        accountId: 'account-pay',
        transactionId: 'tx-2',
        paidOn: DateTime(2026, 10, 16),
        createdAt: DateTime(2026, 10, 16),
      )),
      throwsA(anything),
    );
    database.deleteCardInvoicePayment('pay-1');
    expect(database.loadCardInvoicePayments(), isEmpty);
  });

  test('migração 18 adiciona ícones a categorias e assinaturas', () {
    final legacy = AppDatabase.openInMemoryFromVersion15ForTest();
    addTearDown(legacy.close);
    expect(legacy.schemaVersion, 20);

    final database = AppDatabase.openInMemory();
    addTearDown(database.close);
    final category = database.loadFinanceCategories().first;
    expect(category.iconKey, isNull);
    expect(category.customIconPath, isNull);
    database.updateFinanceCategoryIcon(category.id, 'pets', null);
    expect(
      database
          .loadFinanceCategories()
          .firstWhere((c) => c.id == category.id)
          .iconKey,
      'pets',
    );

    database.insertSubscription(Subscription(
      id: 'sub-1',
      name: 'Netflix',
      amountInCents: 5590,
      billingDay: 12,
      category: 'Lazer',
      createdAt: DateTime(2026, 10, 1),
      iconKey: 'netflix',
    ));
    final loaded = database.loadSubscriptions().single;
    expect(loaded.iconKey, 'netflix');
    expect(loaded.customIconPath, isNull);
    database.updateSubscription(Subscription(
      id: 'sub-1',
      name: 'Netflix',
      amountInCents: 5590,
      billingDay: 12,
      category: 'Lazer',
      createdAt: DateTime(2026, 10, 1),
      customIconPath: 'C:/x/icone.png',
    ));
    expect(database.loadSubscriptions().single.iconKey, isNull);
    expect(
        database.loadSubscriptions().single.customIconPath, 'C:/x/icone.png');
  });

  test('banco migrado da versão 1 aceita apagar os dados financeiros', () {
    final database = AppDatabase.openInMemoryFromVersion1ForTest();
    addTearDown(database.close);
    database.insertCreditCard(CreditCard(
      id: 'card-v15',
      name: 'Cartão',
      brand: CardBrand.visa,
      lastFour: '4242',
      limitInCents: 500000,
      closingDay: 10,
      dueDay: 17,
      colorValue: 0xFF245943,
      createdAt: DateTime(2026, 10, 1),
    ));
    database.insertAccount(Account(
      id: 'account-pay',
      name: 'Conta',
      openingBalanceInCents: 100000,
      createdAt: DateTime(2026, 10, 1),
    ));
    database.insertCardInvoicePayment(CardInvoicePayment(
      id: 'pay-1',
      cardId: 'card-v15',
      cycleClosingOn: DateTime(2026, 10, 10),
      amountInCents: 5000,
      accountId: 'account-pay',
      transactionId: 'tx-1',
      paidOn: DateTime(2026, 10, 15),
      createdAt: DateTime(2026, 10, 15),
    ));
    database.savePreference('profile_name', 'Ana');
    database.savePreference('profile_income_cents', '500000');
    database.savePreference('theme', 'gold');

    database.resetFinancialData();

    expect(database.loadCardPurchases(), isEmpty);
    expect(database.loadCardInvoicePayments(), isEmpty);
    expect(database.loadCreditCards(), isEmpty);
    expect(database.loadAccounts(), isEmpty);
    expect(database.loadGoalCategories(), contains('Reserva'));
    expect(database.loadFinanceCategories(), isNotEmpty);
    expect(database.loadSalaryAllocation().essentialsPercent, 50);
    expect(database.loadPreference('profile_income_cents'), isNull);
    expect(database.loadPreference('profile_name'), 'Ana');
    expect(database.loadPreference('theme'), 'gold');
    expect(database.schemaVersion, 20);
  });
}
