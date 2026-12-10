import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organiza/presentation/liquid_glass.dart';
import 'package:organiza/presentation/organiza_theme.dart';

Widget _host(Widget child, {bool reduced = false}) => MaterialApp(
      theme: OrganizaTheme.light(),
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: Scaffold(body: Center(child: child)),
      ),
    );

void main() {
  testWidgets('botão líquido enche, mostra Pago e só então conclui',
      (tester) async {
    var completed = 0;
    await tester.pumpWidget(_host(LiquidPayButton(
      label: 'Confirmar pagamento',
      doneLabel: 'Pago',
      onCompleted: () => completed++,
    )));
    await tester.tap(find.text('Confirmar pagamento'));
    var frames = 0;
    while (find.text('Pago').evaluate().isEmpty && frames < 30) {
      await tester.pump(const Duration(milliseconds: 100));
      frames++;
    }
    expect(find.text('Pago'), findsWidgets);
    expect(frames, greaterThanOrEqualTo(7), reason: 'enche antes de concluir');
    expect(completed, 0);
    await tester.pump(const Duration(milliseconds: 400));
    expect(completed, 1);
  });

  testWidgets('sem animações o botão conclui na hora', (tester) async {
    var completed = 0;
    await tester.pumpWidget(_host(
      LiquidPayButton(
        label: 'Confirmar pagamento',
        doneLabel: 'Pago',
        onCompleted: () => completed++,
      ),
      reduced: true,
    ));
    await tester.tap(find.text('Confirmar pagamento'));
    expect(completed, 1);
  });

  testWidgets('água acalma e não deixa animação infinita', (tester) async {
    await tester.pumpWidget(_host(const SizedBox(
      width: 300,
      height: 180,
      child: LiquidFill(level: 1.4, color: Colors.blue, tilt: .5),
    )));
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);
    expect(tester.takeException(), isNull);
  });
}
