import 'package:flutter_test/flutter_test.dart';
import 'package:organiza/application/organiza_store.dart';
import 'package:organiza/domain/models.dart';

void main() {
  test('apagar dados financeiros zera o dinheiro e mantém perfil e aparência',
      () {
    final store = OrganizaStore.inMemory();
    addTearDown(store.dispose);
    final fresh = OrganizaStore.inMemory();
    addTearDown(fresh.dispose);

    // Preferências e perfil, que devem sobreviver.
    store.saveProfile(name: 'Ana', incomeInCents: 500000);
    store.savePetName('Bolinha');
    store.saveThemePreference('gold');
    store.saveClassicLayoutPreference(true);
    store.updateMobileQuickPages([0, 3, 6, 8]);

    // Dados financeiros de todas as áreas.
    store.addAccount('Principal', 100000);
    final accountId = store.accounts.single.id;
    store.addTransaction(
        accountId: accountId,
        type: TransactionType.expense,
        amountInCents: 2500,
        description: 'Café',
        category: 'Alimentação');
    store.addTask('Pagar boleto');
    store.addShoppingItem(name: 'Fone', quantity: 1);
    store.addCreditCard(
        name: 'Roxo',
        brand: CardBrand.values.first,
        lastFour: '1234',
        limitInCents: 300000,
        closingDay: 5,
        dueDay: 12,
        colorValue: 0xFF7A3CFF);
    store.addCardPurchase(
        cardId: store.creditCards.single.id,
        description: 'Mercado',
        amountInCents: 9000,
        installments: 3);
    store.addBudget(category: 'Alimentação', limitInCents: 80000);
    store.addFinancialGoal(
        name: 'Viagem', targetInCents: 400000, initialSavedInCents: 1000);
    store.addGoalCategory('Casamento');
    store.addFinanceCategory('Coleção de selos', TransactionType.expense);
    store.addSalaryAllocationBucket(name: 'Coleções', percent: 0);

    store.resetFinancialData();

    expect(store.accounts, isEmpty);
    expect(store.transactions, isEmpty);
    expect(store.tasks, isEmpty);
    expect(store.shoppingItems, isEmpty);
    expect(store.creditCards, isEmpty);
    expect(store.cardPurchases, isEmpty);
    expect(store.budgets, isEmpty);
    expect(store.subscriptions, isEmpty);
    expect(store.investments, isEmpty);
    expect(store.financialGoals, isEmpty);
    expect(store.salarySchedules, isEmpty);
    expect(store.balance, 0);
    expect(store.profileIncomeInCents, 0);

    // Listas de apoio voltam ao padrão de uma instalação nova.
    expect(store.goalCategories, fresh.goalCategories);
    expect(store.financeCategories.map((item) => item.name).toList(),
        fresh.financeCategories.map((item) => item.name).toList());
    expect(store.salaryAllocationBuckets.map((item) => item.name).toList(),
        fresh.salaryAllocationBuckets.map((item) => item.name).toList());

    // O que não é dinheiro continua igual.
    expect(store.profileName, 'Ana');
    expect(store.petName, 'Bolinha');
    expect(store.themePreference, 'gold');
    expect(store.classicLayout, isTrue);
    expect(store.mobileQuickPages, [0, 3, 6, 8]);

    // O app continua utilizável depois do reset.
    store.addAccount('Nova conta', 0);
    expect(store.accounts.single.name, 'Nova conta');
  });

  test('reset sobrevive a reabrir os dados', () {
    final store = OrganizaStore.inMemory();
    addTearDown(store.dispose);
    store.addAccount('Principal', 100000);
    store.resetFinancialData();
    store.reload();
    expect(store.accounts, isEmpty);
  });
}
