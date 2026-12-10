import 'package:flutter_test/flutter_test.dart';
import 'package:organiza/domain/financial_rules.dart';
import 'package:organiza/domain/models.dart';

void main() {
  final now = DateTime(2026, 9, 10);
  final primary = Account(
      id: 'a',
      name: 'Principal',
      openingBalanceInCents: 100000,
      createdAt: now);
  final reserve = Account(
      id: 'b', name: 'Reserva', openingBalanceInCents: 0, createdAt: now);

  test('saldo incorpora receita, despesa e transferência uma única vez', () {
    final items = [
      TransactionRecord(
          id: '1',
          accountId: 'a',
          type: TransactionType.income,
          amountInCents: 20000,
          description: 'Freela',
          occurredOn: now,
          createdAt: now),
      TransactionRecord(
          id: '2',
          accountId: 'a',
          type: TransactionType.expense,
          amountInCents: 15000,
          description: 'Mercado',
          occurredOn: now,
          createdAt: now),
      TransactionRecord(
          id: '3',
          accountId: 'a',
          destinationAccountId: 'b',
          type: TransactionType.transfer,
          amountInCents: 30000,
          description: 'Reserva',
          occurredOn: now,
          createdAt: now),
    ];
    expect(FinancialRules.accountBalance(primary, items), 75000);
    expect(FinancialRules.accountBalance(reserve, items), 30000);
    expect(FinancialRules.currentBalance([primary, reserve], items), 105000);
  });

  test('total mensal não mistura outro mês nem transferência', () {
    final items = [
      TransactionRecord(
          id: '1',
          accountId: 'a',
          type: TransactionType.expense,
          amountInCents: 1000,
          description: 'Setembro',
          occurredOn: now,
          createdAt: now),
      TransactionRecord(
          id: '2',
          accountId: 'a',
          type: TransactionType.expense,
          amountInCents: 4000,
          description: 'Agosto',
          occurredOn: DateTime(2026, 8, 31),
          createdAt: now),
      TransactionRecord(
          id: '3',
          accountId: 'a',
          destinationAccountId: 'b',
          type: TransactionType.transfer,
          amountInCents: 9000,
          description: 'Transferência',
          occurredOn: now,
          createdAt: now),
    ];
    expect(
        FinancialRules.monthTotal(items, now, TransactionType.expense), 1000);
  });

  test('valores inválidos não entram na regra financeira', () {
    expect(FinancialRules.isValidAmount(0), isFalse);
    expect(FinancialRules.isValidAmount(-1), isFalse);
    expect(FinancialRules.isValidAmount(100), isTrue);
  });

  test('fluxo do mês por conta soma entradas, saídas e transferências', () {
    final month = DateTime(2026, 9, 1);
    TransactionRecord item(String id, TransactionType type, int cents,
            {String account = 'a',
            String? destination,
            DateTime? on,
            bool settled = true}) =>
        TransactionRecord(
          id: id,
          accountId: account,
          destinationAccountId: destination,
          type: type,
          amountInCents: cents,
          description: id,
          occurredOn: on ?? DateTime(2026, 9, 5),
          createdAt: DateTime(2026, 9, 5),
          isSettled: settled,
        );
    final flow = FinancialRules.accountMonthFlow(
        'a',
        [
          item('salario', TransactionType.income, 500000),
          item('mercado', TransactionType.expense, 30000),
          item('envio', TransactionType.transfer, 10000, destination: 'b'),
          item('recebido', TransactionType.transfer, 7000,
              account: 'b', destination: 'a'),
          item('pendente', TransactionType.expense, 9999, settled: false),
          item('agosto', TransactionType.income, 1234,
              on: DateTime(2026, 8, 30)),
          item('outra', TransactionType.expense, 555, account: 'b'),
        ],
        month);
    expect(flow.incoming, 507000);
    expect(flow.outgoing, 40000);
  });
}
