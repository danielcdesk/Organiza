import 'package:flutter_test/flutter_test.dart';
import 'package:organiza/domain/credit_card_rules.dart';
import 'package:organiza/domain/models.dart';

void main() {
  final card = CreditCard(
    id: 'card-1',
    name: 'Principal',
    brand: CardBrand.visa,
    lastFour: '4242',
    limitInCents: 500000,
    closingDay: 10,
    dueDay: 17,
    colorValue: 0xFF245943,
    createdAt: DateTime(2026, 9, 1),
  );

  CardPurchase purchase(String id, DateTime date, int cents) => CardPurchase(
        id: id,
        cardId: card.id,
        description: id,
        amountInCents: cents,
        purchasedOn: date,
        installments: 1,
        createdAt: date,
      );

  test('ciclo fecha no mês atual antes do fechamento', () {
    expect(
      CreditCardRules.currentCycleClosingDate(card, DateTime(2026, 9, 5)),
      DateTime(2026, 9, 10),
    );
  });

  test('ciclo avança para o mês seguinte após o fechamento', () {
    expect(
      CreditCardRules.currentCycleClosingDate(card, DateTime(2026, 9, 11)),
      DateTime(2026, 10, 10),
    );
  });

  test('fatura considera apenas compras entre fechamentos', () {
    final purchases = [
      purchase('anterior', DateTime(2026, 8, 10), 10000),
      purchase('ciclo-1', DateTime(2026, 8, 11), 20000),
      purchase('ciclo-2', DateTime(2026, 9, 10), 30000),
      purchase('proximo', DateTime(2026, 9, 11), 40000),
    ];

    expect(
      CreditCardRules.currentInvoiceTotal(
        card,
        purchases,
        DateTime(2026, 9, 10),
      ),
      50000,
    );
    expect(
      CreditCardRules.availableLimit(card, purchases, DateTime(2026, 9, 10)),
      450000,
    );
  });

  test('parcelamento distribui valor entre faturas e reserva o limite', () {
    final purchase = CardPurchase(
      id: 'parcelada',
      cardId: card.id,
      description: 'Notebook',
      amountInCents: 120000,
      purchasedOn: DateTime(2026, 8, 12),
      installments: 12,
      createdAt: DateTime(2026, 8, 12),
    );

    expect(
      CreditCardRules.currentInvoiceTotal(
          card,
          [
            purchase,
          ],
          DateTime(2026, 10, 5)),
      10000,
    );
    expect(
      CreditCardRules.outstandingBalance(
          card,
          [
            purchase,
          ],
          DateTime(2026, 10, 5)),
      110000,
    );
    expect(
      CreditCardRules.availableLimit(card, [purchase], DateTime(2026, 10, 5)),
      390000,
    );
  });

  test(
    'progresso usa parcelas explicitamente marcadas no cartão',
    () {
      final purchase = CardPurchase(
        id: 'purchase-progress',
        cardId: card.id,
        description: 'Notebook',
        amountInCents: 120000,
        purchasedOn: DateTime(2026, 8, 12),
        installments: 3,
        createdAt: DateTime(2026, 8, 12),
      );
      final result = CreditCardRules.installmentProgress(
        CardPurchase(
          id: purchase.id,
          cardId: purchase.cardId,
          description: purchase.description,
          amountInCents: purchase.amountInCents,
          purchasedOn: purchase.purchasedOn,
          installments: purchase.installments,
          createdAt: purchase.createdAt,
          paidInstallments: {1},
        ),
      );
      expect(result.paid, 1);
      expect(result.remaining, 2);
      expect(result.ratio, closeTo(1 / 3, 0.001));
    },
  );

  test('progresso considera somente as parcelas marcadas no cartão', () {
    final purchase = CardPurchase(
      id: 'purchase-unlinked',
      cardId: card.id,
      description: 'Notebook',
      amountInCents: 120000,
      purchasedOn: DateTime(2026, 8, 12),
      installments: 3,
      createdAt: DateTime(2026, 8, 12),
    );
    final result = CreditCardRules.installmentProgress(purchase);
    expect(result.ratio, 0);
    expect(result.paid, 0);
    expect(result.remaining, 3);
  });

  group('pagamento de fatura', () {
    CardPurchase installmentPurchase(
            String id, DateTime date, int cents, int installments,
            {Set<int> paid = const {}}) =>
        CardPurchase(
          id: id,
          cardId: card.id,
          description: id,
          amountInCents: cents,
          purchasedOn: date,
          installments: installments,
          createdAt: date,
          paidInstallments: paid,
        );

    test('fatura não paga exclui parcelas já marcadas', () {
      final purchases = [
        installmentPurchase('a', DateTime(2026, 9, 2), 30000, 3),
        installmentPurchase('b', DateTime(2026, 9, 3), 5000, 1, paid: {1}),
      ];
      expect(
        CreditCardRules.unpaidInvoiceTotal(
            card, purchases, DateTime(2026, 9, 10)),
        10000,
      );
      expect(
        CreditCardRules.invoiceInstallments(
            card, purchases, DateTime(2026, 10, 10)),
        {'a': 2},
      );
    });

    test('fatura mais antiga não paga vem antes do ciclo atual', () {
      final purchases = [
        installmentPurchase('a', DateTime(2026, 9, 2), 30000, 3),
      ];
      expect(
        CreditCardRules.oldestUnpaidInvoiceClosing(
            card, purchases, DateTime(2026, 10, 5)),
        DateTime(2026, 9, 10),
      );
      final paidFirst = [
        installmentPurchase('a', DateTime(2026, 9, 2), 30000, 3, paid: {1}),
      ];
      expect(
        CreditCardRules.oldestUnpaidInvoiceClosing(
            card, paidFirst, DateTime(2026, 10, 5)),
        DateTime(2026, 10, 10),
      );
      final allPaid = [
        installmentPurchase('a', DateTime(2026, 9, 2), 30000, 3,
            paid: {1, 2, 3}),
      ];
      expect(
        CreditCardRules.oldestUnpaidInvoiceClosing(
            card, allPaid, DateTime(2026, 10, 5)),
        isNull,
      );
    });

    test('parcelas pagas liberam o limite', () {
      final open = [installmentPurchase('a', DateTime(2026, 9, 2), 30000, 3)];
      final paid = [
        installmentPurchase('a', DateTime(2026, 9, 2), 30000, 3, paid: {1}),
      ];
      final reference = DateTime(2026, 9, 5);
      expect(CreditCardRules.availableLimit(card, open, reference), 470000);
      expect(CreditCardRules.availableLimit(card, paid, reference), 480000);
    });
  });
}
