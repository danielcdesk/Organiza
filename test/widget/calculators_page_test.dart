import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organiza/presentation/calculators_page.dart';
import 'package:organiza/presentation/organiza_theme.dart';

Future<void> _pumpPage(WidgetTester tester, double width) async {
  tester.view.physicalSize = Size(width, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(MaterialApp(
    theme: OrganizaTheme.dark(),
    home: const Scaffold(body: CalculatorsPage()),
  ));
  await tester.pumpAndSettle();
}

Future<void> _choose(WidgetTester tester, String label) async {
  await tester.tap(find.widgetWithText(ChoiceChip, label));
  await tester.pumpAndSettle();
}

Future<void> _enter(WidgetTester tester, String key, String text) async {
  final field = find.byKey(Key(key));
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
  await tester.pumpAndSettle();
}

Future<void> _selectUnit(WidgetTester tester, String key, String label) async {
  final dropdown = find.byKey(Key(key));
  await tester.ensureVisible(dropdown);
  await tester.tap(dropdown);
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

String _text(WidgetTester tester, String key) =>
    tester.widget<Text>(find.byKey(Key(key))).data!;

void main() {
  for (final width in [390.0, 1280.0]) {
    group('Calculadoras ($width)', () {
      testWidgets('juros compostos mostra totais, gráfico e tabela',
          (tester) async {
        await _pumpPage(tester, width);
        expect(find.text('Preencha a simulação'), findsOneWidget);

        await _enter(tester, 'compound-initial', '10.000');
        await _enter(tester, 'compound-rate', '1');
        await _selectUnit(tester, 'compound-rate-unit', 'ao mês');
        await _enter(tester, 'compound-period', '12');
        await _selectUnit(tester, 'compound-period-unit', 'meses');

        expect(_text(tester, 'compound-total'), 'R\$ 11.268,25');
        expect(_text(tester, 'compound-invested'), 'R\$ 10.000,00');
        expect(_text(tester, 'compound-interest'), 'R\$ 1.268,25');
        expect(find.text('Investido x juros'), findsOneWidget);

        final table = find.byKey(const Key('calculator-table'));
        await tester.ensureVisible(table);
        await tester.tap(table);
        await tester.pumpAndSettle();
        expect(find.text('Total juros'), findsOneWidget);
        expect(find.text('R\$ 11.268,25'), findsWidgets);
        expect(tester.takeException(), isNull);
      });

      testWidgets('poupança usa 0,5% ao mês com Selic acima de 8,5%',
          (tester) async {
        await _pumpPage(tester, width);
        await _choose(tester, 'Poupança');
        await _enter(tester, 'savings-initial', '1000');
        await _enter(tester, 'savings-selic', '15');
        await _enter(tester, 'savings-period', '1');

        // 12 meses a 0,5%: 1.000 * 1,005^12 = 1.061,68
        expect(_text(tester, 'savings-total'), 'R\$ 1.061,68');
        expect(find.textContaining('0,5% ao mês + TR'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('retiradas mostram duração e renda sustentável',
          (tester) async {
        await _pumpPage(tester, width);
        await _choose(tester, 'Retiradas');
        expect(find.text('Informe o saldo'), findsOneWidget);

        await _enter(tester, 'withdrawal-balance', '1000');
        await _enter(tester, 'withdrawal-rate', '0');
        expect(_text(tester, 'withdrawal-sustainable'), 'R\$ 0,00');

        await _enter(tester, 'withdrawal-amount', '300');
        expect(_text(tester, 'withdrawal-duration'), '4 meses');
        expect(_text(tester, 'withdrawal-total'), 'R\$ 1.000,00');

        await _enter(tester, 'withdrawal-rate', '1');
        await _selectUnit(tester, 'withdrawal-rate-unit', 'ao mês');
        await _enter(tester, 'withdrawal-amount', '10');
        expect(_text(tester, 'withdrawal-sustainable'), 'R\$ 10,00');
        expect(_text(tester, 'withdrawal-duration'), 'Para sempre');
        expect(tester.takeException(), isNull);
      });

      testWidgets('calculadora básica faz contas pelos botões', (tester) async {
        await _pumpPage(tester, width);
        await _choose(tester, 'Calculadora');
        for (final key in ['1', '2', '+', '3', '0', '=']) {
          await tester.tap(find.byKey(Key('calc-key-$key')));
          await tester.pump();
        }
        expect(_text(tester, 'calc-display'), '42');
        await tester.tap(find.byKey(const Key('calc-key-C')));
        await tester.pump();
        expect(_text(tester, 'calc-display'), '0');
        expect(tester.takeException(), isNull);
      });
    });
  }
}
