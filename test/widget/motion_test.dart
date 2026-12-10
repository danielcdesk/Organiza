import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organiza/domain/financial_rules.dart';
import 'package:organiza/presentation/motion.dart';

Widget _host(Widget child, {required bool reduce}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduce),
        child: Scaffold(body: child),
      ),
    );

void main() {
  testWidgets('sem animações o valor aparece final no primeiro quadro',
      (tester) async {
    await tester.pumpWidget(_host(
      const CountUpText(
        value: 123456,
        fromZero: true,
        format: FinancialRules.formatBrl,
      ),
      reduce: true,
    ));
    expect(find.text(FinancialRules.formatBrl(123456)), findsOneWidget);
  });

  testWidgets('com animações o valor conta de zero até o final',
      (tester) async {
    await tester.pumpWidget(_host(
      const CountUpText(
        value: 123456,
        fromZero: true,
        format: FinancialRules.formatBrl,
      ),
      reduce: false,
    ));
    expect(find.text(FinancialRules.formatBrl(0)), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text(FinancialRules.formatBrl(123456)), findsOneWidget);
  });

  testWidgets('cascata termina visível e sem timers pendentes', (tester) async {
    await tester.pumpWidget(_host(
      Column(
          children: staggered([for (var i = 0; i < 5; i++) Text('item $i')])),
      reduce: false,
    ));
    await tester.pumpAndSettle();
    final opacity = tester.widget<Opacity>(
      find.ancestor(of: find.text('item 4'), matching: find.byType(Opacity)),
    );
    expect(opacity.opacity, 1);
  });

  testWidgets('ShuffleText embaralha só dígitos e termina no valor exato',
      (tester) async {
    await tester
        .pumpWidget(_host(const ShuffleText('R\$ 1.234,56'), reduce: false));
    await tester.pump(const Duration(milliseconds: 100));
    final frame = tester.widget<Text>(find.byType(Text)).data!;
    expect(frame.length, 'R\$ 1.234,56'.length);
    expect(frame.substring(0, 3), 'R\$ ');
    expect(frame[4], '.');
    await tester.pumpAndSettle();
    expect(find.text('R\$ 1.234,56'), findsOneWidget);

    await tester
        .pumpWidget(_host(const ShuffleText('R\$ 1.234,99'), reduce: false));
    await tester.pump(const Duration(milliseconds: 100));
    final changing = tester.widget<Text>(find.byType(Text)).data!;
    expect(changing.substring(0, 9), 'R\$ 1.234,');
    await tester.pumpAndSettle();
    expect(find.text('R\$ 1.234,99'), findsOneWidget);
  });

  testWidgets('ShuffleText sem animações mostra o valor direto',
      (tester) async {
    await tester
        .pumpWidget(_host(const ShuffleText('R\$ 10,00'), reduce: true));
    expect(find.text('R\$ 10,00'), findsOneWidget);
  });
}
