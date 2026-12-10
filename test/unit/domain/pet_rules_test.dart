import 'package:flutter_test/flutter_test.dart';
import 'package:organiza/domain/models.dart';
import 'package:organiza/domain/pet_rules.dart';

void main() {
  final today = DateTime(2026, 9, 20, 10);

  TransactionRecord tx(String id, TransactionType type, int cents,
          {DateTime? on, bool settled = true, String category = 'Outros'}) =>
      TransactionRecord(
        id: id,
        accountId: 'a',
        type: type,
        amountInCents: cents,
        description: id,
        category: category,
        occurredOn: on ?? DateTime(2026, 9, 5),
        createdAt: DateTime(2026, 9, 5),
        isSettled: settled,
      );

  FinancialGoal goal(String id, int target, int saved) => FinancialGoal(
        id: id,
        name: id,
        targetInCents: target,
        savedInCents: saved,
        createdAt: DateTime(2026, 1, 1),
      );

  PetState evaluate({
    List<TransactionRecord> transactions = const [],
    List<Budget> budgets = const [],
    List<FinancialGoal> goals = const [],
    List<InvestmentPosition> investments = const [],
  }) =>
      PetRules.evaluate(
        transactions: transactions,
        budgets: budgets,
        goals: goals,
        investments: investments,
        today: today,
      );

  test('sem movimento o pet fica cansado e só tem o visual clássico', () {
    final state = evaluate();
    expect(state.mood, PetMood.tired);
    expect(state.unlocked, {'classic'});
  });

  test('sobra de 20% ou mais deixa feliz; menos que isso, tranquilo', () {
    expect(
      evaluate(transactions: [
        tx('salario', TransactionType.income, 100000),
        tx('mercado', TransactionType.expense, 80000),
      ]).mood,
      PetMood.happy,
    );
    expect(
      evaluate(transactions: [
        tx('salario', TransactionType.income, 100000),
        tx('mercado', TransactionType.expense, 90000),
      ]).mood,
      PetMood.calm,
    );
    expect(
      evaluate(transactions: [
        tx('salario', TransactionType.income, 100000),
        tx('mercado', TransactionType.expense, 120000),
      ]).mood,
      PetMood.tired,
    );
  });

  test('conta atrasada preocupa mais que tudo', () {
    final state = evaluate(transactions: [
      tx('salario', TransactionType.income, 100000),
      tx('luz', TransactionType.expense, 9000,
          on: DateTime(2026, 9, 10), settled: false),
    ]);
    expect(state.mood, PetMood.worried);
    expect(state.message, 'Tem uma conta atrasada. Vamos resolver?');
  });

  test('conquistas liberam os visuais', () {
    final state = evaluate(
      transactions: [
        tx('salario', TransactionType.income, 100000),
        tx('mercado', TransactionType.expense, 20000, category: 'Alimentação'),
      ],
      budgets: [
        Budget(
          id: 'b',
          category: 'Alimentação',
          limitInCents: 50000,
          year: 2026,
          month: 9,
          createdAt: DateTime(2026, 9, 1),
        ),
      ],
      goals: [goal('viagem', 1000, 1000), goal('reserva', 500, 600)],
      investments: [
        InvestmentPosition(
          id: 'i',
          name: 'Tesouro',
          type: InvestmentType.fixedIncome,
          investedAmountInCents: 10000,
          currentValueInCents: 11000,
          createdAt: DateTime(2026, 1, 1),
        ),
      ],
    );
    expect(state.unlocked,
        {'classic', 'saver', 'organized', 'investor', 'legend'});

    final partial =
        evaluate(goals: [goal('a', 1000, 1000), goal('b', 1000, 0)]);
    expect(partial.unlocked, {'classic', 'saver'});
  });
}
