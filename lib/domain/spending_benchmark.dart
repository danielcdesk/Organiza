import 'models.dart';

/// Gastos confirmados de um mês comparados com o mês anterior e com a média
/// dos meses anteriores (até seis). Transferências e pendentes ficam de fora.
class SpendingBenchmark {
  const SpendingBenchmark._({
    required this.monthTotal,
    required this.previousTotal,
    required this.averageSixMonths,
    required this.topCategories,
    required this.incomeTotal,
  });

  factory SpendingBenchmark.of(
    Iterable<TransactionRecord> transactions,
    DateTime month,
  ) {
    final start = DateTime(month.year, month.month);
    final expensesByMonth = <int, int>{};
    final categories = <String, int>{};
    var income = 0;
    int key(DateTime date) => date.year * 12 + date.month - 1;
    final current = key(start);
    for (final item in transactions) {
      if (!item.isSettled) continue;
      final k = key(item.occurredOn);
      if (item.type == TransactionType.expense) {
        expensesByMonth.update(k, (value) => value + item.amountInCents,
            ifAbsent: () => item.amountInCents);
        if (k == current) {
          categories.update(item.category, (v) => v + item.amountInCents,
              ifAbsent: () => item.amountInCents);
        }
      } else if (item.type == TransactionType.income && k == current) {
        income += item.amountInCents;
      }
    }
    final previousKeys = [for (var i = 1; i <= 6; i++) current - i];
    final earliest = expensesByMonth.keys
        .where((k) => k < current)
        .fold<int?>(null, (min, k) => min == null || k < min ? k : min);
    final counted =
        earliest == null ? <int>[] : previousKeys.where((k) => k >= earliest);
    final sum =
        counted.fold(0, (total, k) => total + (expensesByMonth[k] ?? 0));
    final ranking = categories.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return SpendingBenchmark._(
      monthTotal: expensesByMonth[current] ?? 0,
      previousTotal: expensesByMonth[current - 1],
      averageSixMonths: counted.isEmpty ? 0 : sum ~/ counted.length,
      topCategories: ranking.take(3).toList(),
      incomeTotal: income,
    );
  }

  final int monthTotal;

  /// `null` quando não há despesas registradas no mês anterior.
  final int? previousTotal;
  final int averageSixMonths;
  final List<MapEntry<String, int>> topCategories;
  final int incomeTotal;

  /// Variação relativa ao mês anterior (−0,1 = gastou 10% menos).
  double? get changeVsPrevious {
    final previous = previousTotal;
    if (previous == null || previous == 0) return null;
    return (monthTotal - previous) / previous;
  }

  /// Parte das receitas do mês que sobrou; `null` sem receitas.
  double? get savingsRate =>
      incomeTotal == 0 ? null : (incomeTotal - monthTotal) / incomeTotal;

  bool get hasData =>
      monthTotal > 0 || previousTotal != null || incomeTotal > 0;
}
