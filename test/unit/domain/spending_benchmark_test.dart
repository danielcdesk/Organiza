import 'package:flutter_test/flutter_test.dart';
import 'package:organiza/domain/models.dart';
import 'package:organiza/domain/spending_benchmark.dart';

void main() {
  var seq = 0;
  TransactionRecord tx(TransactionType type, int cents, DateTime day,
          {String category = 'Outros', bool settled = true}) =>
      TransactionRecord(
        id: 't${seq++}',
        accountId: 'a',
        destinationAccountId: type == TransactionType.transfer ? 'b' : null,
        type: type,
        amountInCents: cents,
        description: 'x',
        occurredOn: day,
        createdAt: day,
        category: category,
        isSettled: settled,
      );

  test('compara o mês com o anterior e com a média de 6 meses', () {
    final items = [
      for (var m = 6; m <= 11; m++)
        tx(TransactionType.expense, 300000, DateTime(2026, m, 10)),
      tx(TransactionType.expense, 100000, DateTime(2026, 11, 20)),
      tx(TransactionType.income, 500000, DateTime(2026, 12, 5)),
      tx(TransactionType.expense, 180000, DateTime(2026, 12, 6),
          category: 'Moradia'),
      tx(TransactionType.expense, 50000, DateTime(2026, 12, 7),
          category: 'Alimentação'),
      tx(TransactionType.expense, 20000, DateTime(2026, 12, 8),
          category: 'Saúde'),
      tx(TransactionType.expense, 10000, DateTime(2026, 12, 9),
          category: 'Lazer'),
      tx(TransactionType.expense, 99900, DateTime(2026, 12, 20),
          settled: false),
      tx(TransactionType.transfer, 70000, DateTime(2026, 12, 9)),
    ];

    final result = SpendingBenchmark.of(items, DateTime(2026, 12));

    expect(result.monthTotal, 260000);
    expect(result.previousTotal, 400000);
    expect(result.changeVsPrevious, closeTo(-0.35, 0.0001));
    // jun–nov: 300000 × 6 + 100000 = 1.900.000 / 6
    expect(result.averageSixMonths, 316666);
    expect(result.topCategories.map((e) => e.key),
        ['Moradia', 'Alimentação', 'Saúde']);
    expect(result.savingsRate, closeTo(0.48, 0.0001));
    expect(result.hasData, isTrue);
  });

  test('sem receitas nem histórico não divide por zero', () {
    final result = SpendingBenchmark.of(const [], DateTime(2026, 12));
    expect(result.monthTotal, 0);
    expect(result.changeVsPrevious, isNull);
    expect(result.averageSixMonths, 0);
    expect(result.savingsRate, isNull);
    expect(result.hasData, isFalse);
  });

  test('média considera só meses a partir do primeiro com dados', () {
    final items = [
      tx(TransactionType.expense, 200000, DateTime(2026, 10, 3)),
      tx(TransactionType.expense, 100000, DateTime(2026, 11, 3)),
      tx(TransactionType.expense, 50000, DateTime(2026, 12, 3)),
    ];
    final result = SpendingBenchmark.of(items, DateTime(2026, 12));
    expect(result.averageSixMonths, 150000);
  });
}
