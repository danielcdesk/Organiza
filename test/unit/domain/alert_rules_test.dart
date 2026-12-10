import 'package:flutter_test/flutter_test.dart';
import 'package:organiza/domain/alert_rules.dart';
import 'package:organiza/domain/models.dart';

void main() {
  final today = DateTime(2026, 9, 29, 15);

  TransactionRecord expense(String id, int cents, DateTime on,
          {bool settled = true, String category = 'Outros'}) =>
      TransactionRecord(
        id: id,
        accountId: 'a',
        type: TransactionType.expense,
        amountInCents: cents,
        description: id,
        category: category,
        occurredOn: on,
        createdAt: on,
        isSettled: settled,
      );

  test('sem dados não há avisos', () {
    expect(
      AlertRules.build(
        transactions: const [],
        cards: const [],
        purchases: const [],
        subscriptions: const [],
        budgets: const [],
        today: today,
      ),
      isEmpty,
    );
  });

  test('junta contas em atraso, fatura próxima, assinatura e orçamento', () {
    final card = CreditCard(
      id: 'c',
      name: 'Roxinho',
      brand: CardBrand.visa,
      lastFour: '1234',
      limitInCents: 500000,
      closingDay: 25,
      dueDay: 2,
      colorValue: 0,
      createdAt: DateTime(2026, 1, 1),
    );
    final alerts = AlertRules.build(
      transactions: [
        expense('luz', 12000, DateTime(2026, 9, 20), settled: false),
        expense('agua', 8000, DateTime(2026, 9, 28), settled: false),
        // Pendente, mas ainda não venceu: não é atraso.
        expense('aluguel', 150000, DateTime(2026, 9, 30), settled: false),
        expense('mercado', 70000, DateTime(2026, 9, 10),
            category: 'Alimentação'),
      ],
      cards: [card],
      purchases: [
        CardPurchase(
          id: 'p',
          cardId: 'c',
          description: 'Livro',
          amountInCents: 9000,
          purchasedOn: DateTime(2026, 9, 10),
          installments: 1,
          createdAt: DateTime(2026, 9, 10),
        ),
      ],
      subscriptions: [
        Subscription(
          id: 's1',
          name: 'Streaming',
          amountInCents: 3990,
          billingDay: 30,
          category: 'Lazer',
          createdAt: DateTime(2026, 1, 1),
        ),
        Subscription(
          id: 's2',
          name: 'Academia',
          amountInCents: 9900,
          billingDay: 15,
          category: 'Saúde',
          createdAt: DateTime(2026, 1, 1),
        ),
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
      today: today,
    );

    final byKind = {for (final alert in alerts) alert.kind: alert};
    expect(byKind[FinanceAlertKind.overdue]!.title, '2 contas em atraso');
    expect(byKind[FinanceAlertKind.overdue]!.amountInCents, 20000);
    expect(byKind[FinanceAlertKind.invoice]!.detail, 'Vence em 3 dias');
    expect(byKind[FinanceAlertKind.invoice]!.amountInCents, 9000);
    expect(byKind[FinanceAlertKind.subscription]!.title, 'Streaming');
    expect(byKind[FinanceAlertKind.subscription]!.detail, 'Cobrança amanhã');
    expect(alerts.where((a) => a.title == 'Academia'), isEmpty);
    expect(byKind[FinanceAlertKind.budget]!.amountInCents, 20000);
  });
}
