import 'models.dart';

class InstallmentProgress {
  const InstallmentProgress({
    required this.paid,
    required this.remaining,
  });

  final int paid;
  final int remaining;
  int get total => paid + remaining;
  double get ratio => total == 0 ? 0 : paid / total;
}

class CreditCardRules {
  const CreditCardRules._();

  static DateTime currentCycleClosingDate(CreditCard card, DateTime reference) {
    final monthOffset = reference.day <= card.closingDay ? 0 : 1;
    return _safeDate(
      reference.year,
      reference.month + monthOffset,
      card.closingDay,
    );
  }

  static Iterable<CardPurchase> currentCyclePurchases(
    CreditCard card,
    Iterable<CardPurchase> purchases,
    DateTime reference,
  ) {
    final closing = currentCycleClosingDate(card, reference);
    return purchases.where((purchase) {
      final index = installmentIndex(card, purchase, closing);
      return purchase.cardId == card.id &&
          index >= 1 &&
          index <= purchase.installments;
    });
  }

  static int currentInvoiceTotal(
    CreditCard card,
    Iterable<CardPurchase> purchases,
    DateTime reference,
  ) =>
      currentCyclePurchases(card, purchases, reference).fold(0, (
        total,
        purchase,
      ) {
        final index = installmentIndex(
          card,
          purchase,
          currentCycleClosingDate(card, reference),
        );
        return total + installmentAmount(purchase, index);
      });

  static int installmentIndex(
    CreditCard card,
    CardPurchase purchase,
    DateTime cycleClosing,
  ) {
    final firstClosing = _firstClosingDate(card, purchase.purchasedOn);
    return _monthDifference(firstClosing, cycleClosing) + 1;
  }

  static int installmentAmount(CardPurchase purchase, int oneBasedIndex) {
    if (oneBasedIndex < 1 || oneBasedIndex > purchase.installments) return 0;
    final base = purchase.amountInCents ~/ purchase.installments;
    final remainder = purchase.amountInCents % purchase.installments;
    return base + (oneBasedIndex <= remainder ? 1 : 0);
  }

  /// Progress is explicitly tracked on the card purchase and never inferred
  /// from cash-account transactions.
  static InstallmentProgress installmentProgress(CardPurchase purchase) =>
      InstallmentProgress(
        paid: purchase.paidInstallmentCount,
        remaining: purchase.remainingInstallmentCount,
      );

  static int outstandingBalance(
    CreditCard card,
    Iterable<CardPurchase> purchases,
    DateTime reference,
  ) {
    final closing = currentCycleClosingDate(card, reference);
    var total = 0;
    for (final purchase in purchases.where((item) => item.cardId == card.id)) {
      final purchaseDate = DateTime(
        purchase.purchasedOn.year,
        purchase.purchasedOn.month,
        purchase.purchasedOn.day,
      );
      final referenceDate = DateTime(
        reference.year,
        reference.month,
        reference.day,
      );
      if (purchaseDate.isAfter(referenceDate)) continue;
      final currentIndex = installmentIndex(card, purchase, closing);
      final firstOutstanding = currentIndex < 1 ? 1 : currentIndex;
      for (var index = firstOutstanding;
          index <= purchase.installments;
          index++) {
        // Parcelas pagas (manualmente ou por pagamento de fatura) liberam o limite.
        if (purchase.paidInstallments.contains(index)) continue;
        total += installmentAmount(purchase, index);
      }
    }
    return total;
  }

  /// Parcela que cada compra do cartão tem na fatura que fecha em [closing]
  /// (id da compra → número da parcela).
  static Map<String, int> invoiceInstallments(
    CreditCard card,
    Iterable<CardPurchase> purchases,
    DateTime closing,
  ) =>
      {
        for (final purchase in purchases)
          if (purchase.cardId == card.id)
            if (installmentIndex(card, purchase, closing) case final index
                when index >= 1 && index <= purchase.installments)
              purchase.id: index,
      };

  /// Soma das parcelas ainda não pagas da fatura que fecha em [closing].
  static int unpaidInvoiceTotal(
    CreditCard card,
    Iterable<CardPurchase> purchases,
    DateTime closing,
  ) {
    final byId = {for (final purchase in purchases) purchase.id: purchase};
    var total = 0;
    invoiceInstallments(card, purchases, closing).forEach((id, index) {
      final purchase = byId[id]!;
      if (!purchase.paidInstallments.contains(index)) {
        total += installmentAmount(purchase, index);
      }
    });
    return total;
  }

  /// Fechamento da fatura mais antiga, até o ciclo atual, que ainda tem
  /// parcelas não pagas. `null` quando não há nada a pagar.
  static DateTime? oldestUnpaidInvoiceClosing(
    CreditCard card,
    Iterable<CardPurchase> purchases,
    DateTime reference,
  ) {
    final current = currentCycleClosingDate(card, reference);
    DateTime? oldest;
    for (var back = 0; back < 48; back++) {
      final closing =
          _safeDate(current.year, current.month - back, card.closingDay);
      if (unpaidInvoiceTotal(card, purchases, closing) > 0) oldest = closing;
    }
    return oldest;
  }

  /// Dia de vencimento da fatura que fecha em [closing].
  static DateTime invoiceDueDate(CreditCard card, DateTime closing) {
    final sameMonth = card.dueDay > card.closingDay;
    return _safeDate(
        closing.year, closing.month + (sameMonth ? 0 : 1), card.dueDay);
  }

  static int availableLimit(
    CreditCard card,
    Iterable<CardPurchase> purchases,
    DateTime reference,
  ) =>
      card.limitInCents - outstandingBalance(card, purchases, reference);

  static double usageRatio(
    CreditCard card,
    Iterable<CardPurchase> purchases,
    DateTime reference,
  ) {
    if (card.limitInCents <= 0) return 0;
    return (outstandingBalance(card, purchases, reference) / card.limitInCents)
        .clamp(0, 1);
  }

  static DateTime _firstClosingDate(CreditCard card, DateTime purchaseDate) {
    final monthOffset = purchaseDate.day <= card.closingDay ? 0 : 1;
    return _safeDate(
      purchaseDate.year,
      purchaseDate.month + monthOffset,
      card.closingDay,
    );
  }

  static int _monthDifference(DateTime from, DateTime to) =>
      (to.year - from.year) * 12 + to.month - from.month;

  static DateTime _safeDate(int year, int month, int day) {
    final normalized = DateTime(year, month);
    final lastDay = DateTime(normalized.year, normalized.month + 1, 0).day;
    return DateTime(normalized.year, normalized.month, day.clamp(1, lastDay));
  }
}
