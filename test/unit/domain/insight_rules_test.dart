import 'package:flutter_test/flutter_test.dart';
import 'package:organiza/domain/goal_rules.dart';
import 'package:organiza/domain/insight_rules.dart';
import 'package:organiza/domain/models.dart';

void main() {
  final today = DateTime(2026, 12, 22, 15);

  TransactionRecord expense(
    String id,
    int cents,
    DateTime on, {
    String category = 'Outros',
    String? description,
    bool settled = true,
    TransactionType type = TransactionType.expense,
    TransactionScheduleType schedule = TransactionScheduleType.single,
  }) =>
      TransactionRecord(
        id: id,
        accountId: 'a',
        type: type,
        amountInCents: cents,
        description: description ?? id,
        category: category,
        occurredOn: on,
        createdAt: on,
        isSettled: settled,
        scheduleType: schedule,
      );

  Subscription subscription(String id, int cents, {bool active = true}) =>
      Subscription(
        id: id,
        name: id,
        amountInCents: cents,
        billingDay: 15,
        category: 'Assinaturas',
        createdAt: DateTime(2026, 1, 1),
        isActive: active,
      );

  FinancialGoal goal({
    required int target,
    required int saved,
    DateTime? deadline,
  }) =>
      FinancialGoal(
        id: 'g',
        name: 'Viagem',
        targetInCents: target,
        savedInCents: saved,
        deadline: deadline,
        createdAt: DateTime(2026, 1, 1),
      );

  final card = CreditCard(
    id: 'c',
    name: 'Cartão',
    brand: CardBrand.visa,
    lastFour: '1234',
    limitInCents: 500000,
    closingDay: 25,
    dueDay: 2,
    colorValue: 0,
    createdAt: DateTime(2026, 1, 1),
  );

  List<Insight> build({
    List<TransactionRecord> transactions = const [],
    List<CreditCard> cards = const [],
    List<CardPurchase> purchases = const [],
    List<Subscription> subscriptions = const [],
    List<Budget> budgets = const [],
    List<FinancialGoal> goals = const [],
    DateTime? on,
  }) =>
      InsightRules.build(
        transactions: transactions,
        cards: cards,
        purchases: purchases,
        subscriptions: subscriptions,
        budgets: budgets,
        goals: goals,
        today: on ?? today,
      );

  Iterable<Insight> ofKind(List<Insight> all, InsightKind kind) =>
      all.where((item) => item.kind == kind);

  test('sem dados não há achados', () {
    expect(build(), isEmpty);
  });

  test('reaproveita avisos existentes', () {
    final all = build(transactions: [
      expense('luz', 12000, DateTime(2026, 12, 10), settled: false),
    ]);
    final alert = ofKind(all, InsightKind.alert).single;
    expect(alert.severity, InsightSeverity.attention);
    expect(alert.title, '1 conta em atraso');
  });

  group('categoria acima do normal', () {
    test('aponta categoria 50% acima da média', () {
      final all = build(transactions: [
        expense('o', 20000, DateTime(2026, 10, 5), category: 'Delivery'),
        expense('n', 20000, DateTime(2026, 11, 5), category: 'Delivery'),
        expense('d', 30000, DateTime(2026, 12, 5), category: 'Delivery'),
      ]);
      final item = ofKind(all, InsightKind.categoryAboveNormal).single;
      expect(item.severity, InsightSeverity.warning);
      expect(item.amountInCents, 10000);
      expect(item.title, contains('Delivery'));
      expect(item.title, contains('50%'));
    });

    test('abaixo de 30% não aparece', () {
      final all = build(transactions: [
        expense('o', 20000, DateTime(2026, 10, 5), category: 'Delivery'),
        expense('n', 20000, DateTime(2026, 11, 5), category: 'Delivery'),
        expense('d', 25000, DateTime(2026, 12, 5), category: 'Delivery'),
      ]);
      expect(ofKind(all, InsightKind.categoryAboveNormal), isEmpty);
    });

    test('diferença menor que R\$ 50 não aparece', () {
      final all = build(transactions: [
        expense('o', 10000, DateTime(2026, 10, 5), category: 'Delivery'),
        expense('n', 10000, DateTime(2026, 11, 5), category: 'Delivery'),
        expense('d', 14000, DateTime(2026, 12, 5), category: 'Delivery'),
      ]);
      expect(ofKind(all, InsightKind.categoryAboveNormal), isEmpty);
    });

    test('exige dois meses de histórico', () {
      final all = build(transactions: [
        expense('n', 10000, DateTime(2026, 11, 5), category: 'Delivery'),
        expense('d', 30000, DateTime(2026, 12, 5), category: 'Delivery'),
      ]);
      expect(ofKind(all, InsightKind.categoryAboveNormal), isEmpty);
    });

    test('na virada do ano usa os meses do ano anterior', () {
      final all = build(on: DateTime(2027, 1, 20), transactions: [
        expense('n', 20000, DateTime(2026, 11, 5), category: 'Delivery'),
        expense('d', 20000, DateTime(2026, 12, 5), category: 'Delivery'),
        expense('j', 30000, DateTime(2027, 1, 5), category: 'Delivery'),
      ]);
      expect(ofKind(all, InsightKind.categoryAboveNormal).single.amountInCents,
          10000);
    });
  });

  group('gasto fora do padrão', () {
    final history = [
      expense('s', 15000, DateTime(2026, 9, 5), category: 'Saúde'),
      expense('o', 15000, DateTime(2026, 10, 5), category: 'Saúde'),
      expense('n', 15000, DateTime(2026, 11, 5), category: 'Saúde'),
    ];

    test('aponta despesa muito acima do normal da categoria', () {
      final all = build(transactions: [
        ...history,
        expense('exame', 82000, DateTime(2026, 12, 8), category: 'Saúde'),
      ]);
      final item = ofKind(all, InsightKind.unusualExpense).single;
      expect(item.severity, InsightSeverity.warning);
      expect(item.amountInCents, 82000);
      expect(item.title, contains('Saúde'));
    });

    test('valores abaixo de R\$ 100 não aparecem', () {
      final all = build(transactions: [
        expense('a', 2000, DateTime(2026, 9, 5), category: 'Café'),
        expense('b', 2000, DateTime(2026, 10, 5), category: 'Café'),
        expense('c', 2000, DateTime(2026, 11, 5), category: 'Café'),
        expense('d', 9000, DateTime(2026, 12, 5), category: 'Café'),
      ]);
      expect(ofKind(all, InsightKind.unusualExpense), isEmpty);
    });

    test('parcelas não contam', () {
      final all = build(transactions: [
        ...history,
        expense('tv', 82000, DateTime(2026, 12, 8),
            category: 'Saúde', schedule: TransactionScheduleType.installment),
      ]);
      expect(ofKind(all, InsightKind.unusualExpense), isEmpty);
    });
  });

  group('cobrança duplicada', () {
    test('mesma descrição, valor e dia', () {
      final all = build(transactions: [
        expense('a', 6990, DateTime(2026, 12, 12), description: 'Mercado X'),
        expense('b', 6990, DateTime(2026, 12, 12),
            description: ' mercado  x '),
      ]);
      final item = ofKind(all, InsightKind.duplicateCharge).single;
      expect(item.severity, InsightSeverity.warning);
      expect(item.amountInCents, 6990);
      expect(item.detail, contains('Mercado X'));
    });

    test('valores pequenos repetidos não são apontados', () {
      final all = build(transactions: [
        expense('a', 1500, DateTime(2026, 12, 12), description: 'Café'),
        expense('b', 1500, DateTime(2026, 12, 12), description: 'Café'),
      ]);
      expect(ofKind(all, InsightKind.duplicateCharge), isEmpty);
    });

    test('dias diferentes não são duplicadas', () {
      final all = build(transactions: [
        expense('a', 3990, DateTime(2026, 12, 12), description: 'Mercado X'),
        expense('b', 3990, DateTime(2026, 12, 13), description: 'Mercado X'),
      ]);
      expect(ofKind(all, InsightKind.duplicateCharge), isEmpty);
    });

    test('transferências e pendentes ficam de fora', () {
      final all = build(transactions: [
        expense('a', 3990, DateTime(2026, 12, 12),
            description: 'Poupança', type: TransactionType.transfer),
        expense('b', 3990, DateTime(2026, 12, 12),
            description: 'Poupança', type: TransactionType.transfer),
        expense('c', 5000, DateTime(2026, 12, 23),
            description: 'Luz', settled: false),
        expense('d', 5000, DateTime(2026, 12, 23),
            description: 'Luz', settled: false),
      ]);
      expect(ofKind(all, InsightKind.duplicateCharge), isEmpty);
    });
  });

  test('custo anual das assinaturas ativas', () {
    final all = build(subscriptions: [
      subscription('Streaming', 5000),
      subscription('Academia', 10000),
      subscription('Revista', 9900, active: false),
    ]);
    final item = ofKind(all, InsightKind.subscriptionsYearly).single;
    expect(item.severity, InsightSeverity.tip);
    expect(item.amountInCents, 180000);
    expect(item.title, contains('2 assinaturas'));
  });

  group('parcelamentos terminando', () {
    test('última parcela neste mês libera o valor da parcela', () {
      final all = build(cards: [
        card
      ], purchases: [
        CardPurchase(
          id: 'p',
          cardId: 'c',
          description: 'Geladeira',
          amountInCents: 30000,
          purchasedOn: DateTime(2026, 10, 10),
          installments: 3,
          createdAt: DateTime(2026, 10, 10),
        ),
      ]);
      final item = ofKind(all, InsightKind.installmentsEnding).single;
      expect(item.severity, InsightSeverity.tip);
      expect(item.amountInCents, 10000);
    });

    test('compra à vista não conta', () {
      final all = build(cards: [
        card
      ], purchases: [
        CardPurchase(
          id: 'p',
          cardId: 'c',
          description: 'Mercado',
          amountInCents: 30000,
          purchasedOn: DateTime(2026, 12, 10),
          installments: 1,
          createdAt: DateTime(2026, 12, 10),
        ),
      ]);
      expect(ofKind(all, InsightKind.installmentsEnding), isEmpty);
    });
  });

  group('metas', () {
    test('mostra quanto guardar por mês até o prazo', () {
      final deadline = DateTime(2027, 4, 30);
      final all =
          build(goals: [goal(target: 120000, saved: 20000, deadline: deadline)]);
      final item = ofKind(all, InsightKind.goalPlan).single;
      expect(item.severity, InsightSeverity.tip);
      expect(
          item.amountInCents,
          GoalRules.monthlyContribution(
              targetInCents: 120000,
              savedInCents: 20000,
              deadline: deadline,
              today: today));
      expect(item.amountInCents, 25000);
    });

    test('prazo vencido vira atenção', () {
      final all = build(goals: [
        goal(target: 120000, saved: 20000, deadline: DateTime(2026, 11, 30))
      ]);
      final item = ofKind(all, InsightKind.goalOverdue).single;
      expect(item.severity, InsightSeverity.attention);
      expect(item.amountInCents, 100000);
      expect(item.detail, startsWith('Ainda falta '));
    });

    test('meta cumprida não gera achado', () {
      final all = build(goals: [
        goal(target: 120000, saved: 120000, deadline: DateTime(2026, 11, 30))
      ]);
      expect(all, isEmpty);
    });
  });

  group('resumo do mês', () {
    test('compara com o mês passado', () {
      final all = build(transactions: [
        expense('n', 100000, DateTime(2026, 11, 5)),
        expense('d', 120000, DateTime(2026, 12, 5)),
      ]);
      final item = ofKind(all, InsightKind.monthSummary).single;
      expect(item.severity, InsightSeverity.tip);
      expect(item.amountInCents, 120000);
      expect(item.detail, contains('20%'));
    });

    test('compara só até o mesmo dia do mês passado', () {
      final all = build(on: DateTime(2026, 12, 5), transactions: [
        expense('n1', 10000, DateTime(2026, 11, 3)),
        expense('n2', 90000, DateTime(2026, 11, 20)),
        expense('d', 12000, DateTime(2026, 12, 2)),
      ]);
      final item = ofKind(all, InsightKind.monthSummary).single;
      expect(item.amountInCents, 12000);
      expect(item.detail, contains('20% a mais'));
      expect(item.detail, contains('dia 5'));
    });

    test('sem mês passado não aparece', () {
      final all = build(transactions: [
        expense('d', 120000, DateTime(2026, 12, 5)),
      ]);
      expect(ofKind(all, InsightKind.monthSummary), isEmpty);
    });
  });

  test('mês vazio com histórico não gera achados de categoria', () {
    final all = build(transactions: [
      expense('s', 15000, DateTime(2026, 9, 5), category: 'Saúde'),
      expense('o', 15000, DateTime(2026, 10, 5), category: 'Saúde'),
      expense('n', 15000, DateTime(2026, 11, 5), category: 'Saúde'),
    ]);
    expect(ofKind(all, InsightKind.categoryAboveNormal), isEmpty);
    expect(ofKind(all, InsightKind.unusualExpense), isEmpty);
  });

  test('ordena por gravidade e depois por valor', () {
    final all = build(transactions: [
      expense('luz', 12000, DateTime(2026, 12, 10), settled: false),
      expense('o', 20000, DateTime(2026, 10, 5), category: 'Delivery'),
      expense('n', 20000, DateTime(2026, 11, 5), category: 'Delivery'),
      expense('d', 30000, DateTime(2026, 12, 5), category: 'Delivery'),
    ], subscriptions: [
      subscription('Streaming', 5000),
    ], goals: [
      goal(target: 120000, saved: 20000, deadline: DateTime(2027, 4, 30)),
    ]);
    for (var i = 1; i < all.length; i++) {
      final prev = all[i - 1];
      final cur = all[i];
      expect(prev.severity.index, lessThanOrEqualTo(cur.severity.index));
      if (prev.severity == cur.severity) {
        expect(prev.amountInCents, greaterThanOrEqualTo(cur.amountInCents));
      }
    }
    expect(all.first.severity, InsightSeverity.attention);
    expect(all.last.severity, InsightSeverity.tip);
  });
}
