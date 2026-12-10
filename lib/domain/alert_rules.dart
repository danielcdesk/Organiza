import 'credit_card_rules.dart';
import 'financial_rules.dart';
import 'models.dart';

enum FinanceAlertKind { overdue, invoice, subscription, budget }

/// Aviso local derivado dos dados do usuário. Nada é enviado para fora do
/// dispositivo; a lista é recalculada a cada abertura.
class FinanceAlert {
  const FinanceAlert({
    required this.kind,
    required this.title,
    required this.detail,
    required this.amountInCents,
    this.date,
  });

  final FinanceAlertKind kind;
  final String title;
  final String detail;
  final int amountInCents;
  final DateTime? date;
}

class AlertRules {
  const AlertRules._();

  /// Faturas que vencem em até [invoiceWindowDays] dias.
  static const invoiceWindowDays = 7;

  /// Assinaturas cobradas em até [subscriptionWindowDays] dias.
  static const subscriptionWindowDays = 3;

  static List<FinanceAlert> build({
    required Iterable<TransactionRecord> transactions,
    required Iterable<CreditCard> cards,
    required Iterable<CardPurchase> purchases,
    required Iterable<Subscription> subscriptions,
    required Iterable<Budget> budgets,
    required DateTime today,
  }) {
    final day = _dateOnly(today);
    final alerts = <FinanceAlert>[];

    final overdue = transactions
        .where((item) =>
            item.type == TransactionType.expense &&
            !item.isSettled &&
            _dateOnly(item.occurredOn).isBefore(day))
        .toList();
    if (overdue.isNotEmpty) {
      final total = overdue.fold(0, (sum, item) => sum + item.amountInCents);
      alerts.add(FinanceAlert(
        kind: FinanceAlertKind.overdue,
        title: overdue.length == 1
            ? '1 conta em atraso'
            : '${overdue.length} contas em atraso',
        detail: 'Marque como paga ou ajuste a data em Finanças',
        amountInCents: total,
      ));
    }

    for (final card in cards) {
      var due = _safeDate(day.year, day.month, card.dueDay);
      if (due.isBefore(day)) {
        due = _safeDate(day.year, day.month + 1, card.dueDay);
      }
      final days = due.difference(day).inDays;
      if (days > invoiceWindowDays) continue;
      final closingOffset = card.dueDay > card.closingDay ? 0 : -1;
      final closing =
          _safeDate(due.year, due.month + closingOffset, card.closingDay);
      final amount =
          CreditCardRules.currentInvoiceTotal(card, purchases, closing);
      if (amount <= 0) continue;
      alerts.add(FinanceAlert(
        kind: FinanceAlertKind.invoice,
        title: 'Fatura ${card.name}',
        detail: _when('Vence', days),
        amountInCents: amount,
        date: due,
      ));
    }

    for (final subscription in subscriptions.where((item) => item.isActive)) {
      var billing = _safeDate(day.year, day.month, subscription.billingDay);
      if (billing.isBefore(day)) {
        billing = _safeDate(day.year, day.month + 1, subscription.billingDay);
      }
      final days = billing.difference(day).inDays;
      if (days > subscriptionWindowDays) continue;
      alerts.add(FinanceAlert(
        kind: FinanceAlertKind.subscription,
        title: subscription.name,
        detail: _when('Cobrança', days),
        amountInCents: subscription.amountInCents,
        date: billing,
      ));
    }

    final list = transactions.toList();
    for (final budget in budgets
        .where((item) => item.year == day.year && item.month == day.month)) {
      final spent = FinancialRules.budgetSpent(budget, list);
      if (spent <= budget.limitInCents) continue;
      alerts.add(FinanceAlert(
        kind: FinanceAlertKind.budget,
        title: 'Orçamento de ${budget.category} estourado',
        detail: 'Passou do limite do mês',
        amountInCents: spent - budget.limitInCents,
      ));
    }

    return alerts;
  }

  static String _when(String prefix, int days) => switch (days) {
        0 => '$prefix hoje',
        1 => '$prefix amanhã',
        _ => '$prefix em $days dias',
      };

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  static DateTime _safeDate(int year, int month, int day) {
    final normalized = DateTime(year, month);
    final lastDay = DateTime(normalized.year, normalized.month + 1, 0).day;
    return DateTime(normalized.year, normalized.month, day.clamp(1, lastDay));
  }
}
