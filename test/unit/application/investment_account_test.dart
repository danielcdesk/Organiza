import 'package:flutter_test/flutter_test.dart';
import 'package:organiza/application/organiza_store.dart';
import 'package:organiza/database/app_database.dart';
import 'package:organiza/domain/financial_rules.dart';
import 'package:organiza/domain/models.dart';

void main() {
  Account account(String id, int cents, AccountKind kind) => Account(
        id: id,
        name: id,
        openingBalanceInCents: cents,
        createdAt: DateTime(2026, 12, 1),
        kind: kind,
      );

  test('saldo gastável ignora contas de investimento', () {
    final accounts = [
      account('corrente', 100000, AccountKind.checking),
      account('corretora', 500000, AccountKind.investment),
    ];
    final transfer = TransactionRecord(
      id: 't1',
      accountId: 'corrente',
      destinationAccountId: 'corretora',
      type: TransactionType.transfer,
      amountInCents: 30000,
      description: 'Aporte',
      occurredOn: DateTime(2026, 12, 5),
      createdAt: DateTime(2026, 12, 5),
    );

    expect(FinancialRules.spendableBalance(accounts, [transfer]), 70000);
    expect(
        FinancialRules.investmentAccountsBalance(accounts, [transfer]), 530000);
    // O total de todas as contas não muda com a transferência.
    expect(FinancialRules.currentBalance(accounts, [transfer]), 600000);
  });

  test('conta de investimento fica fora do saldo disponível do app', () {
    final store = OrganizaStore.inMemory();
    addTearDown(store.dispose);
    store.addAccount('Nubank', 100000);
    store.addAccount('Corretora', 500000, kind: AccountKind.investment);

    expect(store.accounts.first.kind, AccountKind.checking);
    expect(store.accounts.last.kind, AccountKind.investment);
    expect(store.balance, 100000);
    expect(store.availableToSpend, 100000);
    expect(store.investmentAccountsBalance, 500000);
    expect(store.spendingAccounts.map((item) => item.name), ['Nubank']);

    store.addTransaction(
      accountId: store.accounts.first.id,
      destinationAccountId: store.accounts.last.id,
      type: TransactionType.transfer,
      amountInCents: 40000,
      description: 'Aporte',
    );
    expect(store.balance, 60000);
    expect(store.investmentAccountsBalance, 540000);

    store.reload();
    expect(store.accounts.last.kind, AccountKind.investment);
  });

  test('editar conta troca o tipo sem mexer no saldo', () {
    final store = OrganizaStore.inMemory();
    addTearDown(store.dispose);
    store.addAccount('Caixinha', 250000);
    final id = store.accounts.single.id;
    expect(store.balance, 250000);

    store.updateAccount(
      id: id,
      name: 'Caixinha',
      currentBalanceInCents: 250000,
      institution: AccountInstitution.generic,
      kind: AccountKind.investment,
    );
    expect(store.accounts.single.kind, AccountKind.investment);
    expect(store.balance, 0);
    expect(store.investmentAccountsBalance, 250000);
  });

  test('backup do schema 18 restaura contas como conta corrente', () {
    final database = AppDatabase.openInMemory();
    addTearDown(database.close);
    database.insertAccount(account('antiga', 1000, AccountKind.checking));
    final snapshot = database.exportSnapshot();
    final tables = Map<String, Object?>.from(snapshot['tables']! as Map);
    tables['accounts'] = [
      for (final row in tables['accounts']! as List)
        Map<String, Object?>.from(row as Map)..remove('account_kind'),
    ];
    database.restoreSnapshot({'schemaVersion': 18, 'tables': tables});
    expect(database.loadAccounts().single.kind, AccountKind.checking);
  });
}
