import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organiza/domain/models.dart';
import 'package:organiza/presentation/organiza_theme.dart';
import 'package:organiza/presentation/spending_benchmark_card.dart';

void main() {
  var seq = 0;
  TransactionRecord tx(TransactionType type, int cents, DateTime day,
          {String category = 'Outros'}) =>
      TransactionRecord(
        id: 't${seq++}',
        accountId: 'a',
        type: type,
        amountInCents: cents,
        description: 'x',
        occurredOn: day,
        createdAt: day,
        category: category,
        isSettled: true,
      );

  Future<void> pump(WidgetTester tester, List<TransactionRecord> items,
      {bool hide = false}) async {
    await tester.pumpWidget(MaterialApp(
      theme: OrganizaTheme.light(),
      home: Scaffold(
        body: SingleChildScrollView(
          child: SpendingBenchmarkCard(
            transactions: items,
            month: DateTime(2026, 12),
            hideValues: hide,
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  final items = [
    tx(TransactionType.expense, 400000, DateTime(2026, 11, 3)),
    tx(TransactionType.income, 500000, DateTime(2026, 12, 2)),
    tx(TransactionType.expense, 180000, DateTime(2026, 12, 4),
        category: 'Moradia'),
    tx(TransactionType.expense, 80000, DateTime(2026, 12, 5),
        category: 'Alimentação'),
  ];

  testWidgets('mostra queda em relação ao mês anterior e taxa de economia',
      (tester) async {
    await pump(tester, items);
    expect(find.text('35% menos que o mês anterior'), findsOneWidget);
    expect(find.text('Média 6 meses'), findsOneWidget);
    expect(find.textContaining('Moradia'), findsOneWidget);
    expect(find.text('48%'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('oculta valores quando pedido', (tester) async {
    await pump(tester, items, hide: true);
    expect(find.textContaining('R\$'), findsNothing);
    expect(find.text('••••••'), findsWidgets);
  });

  testWidgets('sem dados mostra orientação', (tester) async {
    await pump(tester, const []);
    expect(find.byKey(const Key('spending-benchmark')), findsNothing);
    expect(find.textContaining('Registre despesas'), findsOneWidget);
  });
}
