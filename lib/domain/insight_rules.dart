import 'alert_rules.dart';
import 'credit_card_rules.dart';
import 'financial_rules.dart';
import 'goal_rules.dart';
import 'models.dart';

enum InsightSeverity { attention, warning, tip }

enum InsightKind {
  alert,
  categoryAboveNormal,
  unusualExpense,
  duplicateCharge,
  subscriptionsYearly,
  installmentsEnding,
  goalPlan,
  goalOverdue,
  monthSummary,
}

/// Achado escrito sobre as finanças do usuário, calculado só no aparelho a
/// partir do que foi lançado. Nada é enviado para fora do dispositivo.
class Insight {
  const Insight({
    required this.kind,
    required this.severity,
    required this.title,
    required this.detail,
    required this.amountInCents,
  });

  final InsightKind kind;
  final InsightSeverity severity;
  final String title;
  final String detail;
  final int amountInCents;
}

class InsightRules {
  const InsightRules._();

  /// Alta mínima (relativa e absoluta) para apontar uma categoria.
  static const categoryRiseRatio = 0.30;
  static const categoryRiseMinInCents = 5000;
  static const categoryMinHistoryMonths = 2;

  /// Despesa avulsa muito acima do normal da categoria.
  static const unusualMinInCents = 10000;
  static const unusualMedianFactor = 3;
  static const unusualMinHistoryItems = 3;

  /// Repetições abaixo disso (cafés, passagens) são comuns e não viram achado.
  static const duplicateMinInCents = 5000;

  static const historyMonths = 6;

  static List<Insight> build({
    required Iterable<TransactionRecord> transactions,
    required Iterable<CreditCard> cards,
    required Iterable<CardPurchase> purchases,
    required Iterable<Subscription> subscriptions,
    required Iterable<Budget> budgets,
    required Iterable<FinancialGoal> goals,
    required DateTime today,
  }) {
    final day = DateTime(today.year, today.month, today.day);
    final list = transactions.toList();
    final current = _monthKey(day);
    final settledExpenses = list
        .where((item) => item.type == TransactionType.expense && item.isSettled)
        .toList();

    final insights = <Insight>[
      for (final alert in AlertRules.build(
        transactions: list,
        cards: cards,
        purchases: purchases,
        subscriptions: subscriptions,
        budgets: budgets,
        today: day,
      ))
        Insight(
          kind: InsightKind.alert,
          severity: alert.kind == FinanceAlertKind.overdue ||
                  alert.kind == FinanceAlertKind.budget
              ? InsightSeverity.attention
              : InsightSeverity.warning,
          title: alert.title,
          detail: alert.detail,
          amountInCents: alert.amountInCents,
        ),
      ..._categoriesAboveNormal(settledExpenses, current),
      ..._unusualExpenses(settledExpenses, current),
      ..._duplicateCharges(settledExpenses, current),
      ..._subscriptionsYearly(subscriptions),
      ..._installmentsEnding(cards, purchases, day),
      ..._goals(goals, day),
      ..._monthSummary(list, day),
    ];

    insights.sort((a, b) {
      final bySeverity = a.severity.index.compareTo(b.severity.index);
      if (bySeverity != 0) return bySeverity;
      return b.amountInCents.compareTo(a.amountInCents);
    });
    return insights;
  }

  static Iterable<Insight> _categoriesAboveNormal(
    List<TransactionRecord> expenses,
    int current,
  ) sync* {
    // categoria → (chave do mês → total)
    final byCategory = <String, Map<int, int>>{};
    for (final item in expenses) {
      final key = _monthKey(item.occurredOn);
      if (key > current || key < current - historyMonths) continue;
      byCategory
          .putIfAbsent(item.category, () => {})
          .update(key, (v) => v + item.amountInCents,
              ifAbsent: () => item.amountInCents);
    }
    for (final entry in byCategory.entries) {
      final months = entry.value;
      final monthTotal = months[current] ?? 0;
      if (monthTotal == 0) continue;
      final previous = months.entries.where((e) => e.key < current).toList();
      if (previous.length < categoryMinHistoryMonths) continue;
      final average =
          previous.fold(0, (sum, e) => sum + e.value) ~/ previous.length;
      if (average <= 0) continue;
      final rise = monthTotal - average;
      if (rise < categoryRiseMinInCents) continue;
      if (rise / average < categoryRiseRatio) continue;
      final percent = (rise * 100 / average).round();
      yield Insight(
        kind: InsightKind.categoryAboveNormal,
        severity: InsightSeverity.warning,
        title: '${entry.key} $percent% acima do normal',
        detail:
            'Média de ${FinancialRules.formatBrl(average)} nos meses anteriores',
        amountInCents: rise,
      );
    }
  }

  static Iterable<Insight> _unusualExpenses(
    List<TransactionRecord> expenses,
    int current,
  ) sync* {
    final history = <String, List<int>>{};
    for (final item in expenses) {
      final key = _monthKey(item.occurredOn);
      if (key >= current || key < current - historyMonths) continue;
      history.putIfAbsent(item.category, () => []).add(item.amountInCents);
    }
    for (final item in expenses) {
      if (_monthKey(item.occurredOn) != current) continue;
      if (item.scheduleType != TransactionScheduleType.single) continue;
      if (item.amountInCents < unusualMinInCents) continue;
      final past = history[item.category];
      if (past == null || past.length < unusualMinHistoryItems) continue;
      final median = _median(past);
      if (median <= 0 || item.amountInCents < median * unusualMedianFactor) {
        continue;
      }
      yield Insight(
        kind: InsightKind.unusualExpense,
        severity: InsightSeverity.warning,
        title: 'Gasto fora do padrão em ${item.category}',
        detail:
            '${item.description.trim()} · o normal é ${FinancialRules.formatBrl(median)}',
        amountInCents: item.amountInCents,
      );
    }
  }

  static Iterable<Insight> _duplicateCharges(
    List<TransactionRecord> expenses,
    int current,
  ) sync* {
    final groups = <String, List<TransactionRecord>>{};
    for (final item in expenses) {
      if (_monthKey(item.occurredOn) != current) continue;
      if (item.scheduleType != TransactionScheduleType.single) continue;
      if (item.amountInCents < duplicateMinInCents) continue;
      final date = item.occurredOn;
      final key = '${_normalize(item.description)}|${item.amountInCents}|'
          '${date.year}-${date.month}-${date.day}';
      groups.putIfAbsent(key, () => []).add(item);
    }
    for (final group in groups.values.where((g) => g.length > 1)) {
      final first = group.first;
      final date = first.occurredOn;
      yield Insight(
        kind: InsightKind.duplicateCharge,
        severity: InsightSeverity.warning,
        title: 'Possível cobrança duplicada',
        detail: '${first.description.trim()} · ${group.length}× em '
            '${_two(date.day)}/${_two(date.month)}',
        amountInCents: first.amountInCents * (group.length - 1),
      );
    }
  }

  static Iterable<Insight> _subscriptionsYearly(
    Iterable<Subscription> subscriptions,
  ) sync* {
    final active = subscriptions.where((item) => item.isActive).toList();
    if (active.isEmpty) return;
    final monthly = active.fold(0, (sum, item) => sum + item.amountInCents);
    yield Insight(
      kind: InsightKind.subscriptionsYearly,
      severity: InsightSeverity.tip,
      title: active.length == 1
          ? '1 assinatura custa por ano'
          : '${active.length} assinaturas custam por ano',
      detail: '${FinancialRules.formatBrl(monthly)} por mês, se nada mudar',
      amountInCents: monthly * 12,
    );
  }

  static Iterable<Insight> _installmentsEnding(
    Iterable<CreditCard> cards,
    Iterable<CardPurchase> purchases,
    DateTime day,
  ) sync* {
    final byId = {for (final card in cards) card.id: card};
    var count = 0;
    var freed = 0;
    for (final purchase in purchases) {
      if (purchase.installments <= 1) continue;
      final card = byId[purchase.cardId];
      if (card == null) continue;
      final closing = CreditCardRules.currentCycleClosingDate(card, day);
      final index = CreditCardRules.installmentIndex(card, purchase, closing);
      if (index != purchase.installments) continue;
      count++;
      freed += CreditCardRules.installmentAmount(purchase, 1);
    }
    if (count == 0) return;
    yield Insight(
      kind: InsightKind.installmentsEnding,
      severity: InsightSeverity.tip,
      title: count == 1
          ? '1 parcelamento termina nesta fatura'
          : '$count parcelamentos terminam nesta fatura',
      detail: 'Libera esse valor por mês a partir da próxima',
      amountInCents: freed,
    );
  }

  static Iterable<Insight> _goals(
    Iterable<FinancialGoal> goals,
    DateTime day,
  ) sync* {
    for (final goal in goals) {
      final remaining = goal.targetInCents - goal.savedInCents;
      final deadline = goal.deadline;
      if (remaining <= 0 || deadline == null) continue;
      final monthly = GoalRules.monthlyContribution(
        targetInCents: goal.targetInCents,
        savedInCents: goal.savedInCents,
        deadline: deadline,
        today: day,
      );
      if (monthly == null) {
        yield Insight(
          kind: InsightKind.goalOverdue,
          severity: InsightSeverity.attention,
          title: 'Prazo da meta ${goal.name} passou',
          detail: 'Ainda falta esse valor; ajuste o prazo em Metas',
          amountInCents: remaining,
        );
        continue;
      }
      yield Insight(
        kind: InsightKind.goalPlan,
        severity: InsightSeverity.tip,
        title: 'Guarde por mês para ${goal.name}',
        detail: 'Até ${_monthNames[deadline.month - 1]}/${deadline.year}',
        amountInCents: monthly,
      );
    }
  }

  static Iterable<Insight> _monthSummary(
    List<TransactionRecord> transactions,
    DateTime day,
  ) sync* {
    // Compara o mês até hoje com o mês passado até o mesmo dia, para não
    // confrontar um mês pela metade com um mês inteiro.
    final current = _monthKey(day);
    final previousLastDay = DateTime(day.year, day.month, 0).day;
    final cutoff = day.day < previousLastDay ? day.day : previousLastDay;
    var monthTotal = 0;
    var previousTotal = 0;
    var hasPrevious = false;
    for (final item in transactions) {
      if (item.type != TransactionType.expense || !item.isSettled) continue;
      final key = _monthKey(item.occurredOn);
      if (key == current && item.occurredOn.day <= day.day) {
        monthTotal += item.amountInCents;
      } else if (key == current - 1) {
        hasPrevious = true;
        if (item.occurredOn.day <= cutoff) previousTotal += item.amountInCents;
      }
    }
    if (!hasPrevious || previousTotal == 0) return;
    final change = (monthTotal - previousTotal) / previousTotal;
    final percent = (change.abs() * 100).round();
    final reference = 'até o dia ${day.day} do mês passado';
    yield Insight(
      kind: InsightKind.monthSummary,
      severity: InsightSeverity.tip,
      title: 'Gastos do mês até agora',
      detail: percent == 0
          ? 'Igual ao gasto $reference'
          : '$percent% ${change > 0 ? 'a mais' : 'a menos'} que $reference',
      amountInCents: monthTotal,
    );
  }

  static const _monthNames = [
    'jan', 'fev', 'mar', 'abr', 'mai', 'jun', //
    'jul', 'ago', 'set', 'out', 'nov', 'dez',
  ];

  static int _monthKey(DateTime date) => date.year * 12 + date.month - 1;

  static String _normalize(String value) =>
      value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  static String _two(int value) => value.toString().padLeft(2, '0');

  static int _median(List<int> values) {
    final sorted = [...values]..sort();
    final mid = sorted.length ~/ 2;
    return sorted.length.isOdd
        ? sorted[mid]
        : (sorted[mid - 1] + sorted[mid]) ~/ 2;
  }
}
