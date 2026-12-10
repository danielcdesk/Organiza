import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organiza/application/organiza_store.dart';
import 'package:organiza/domain/models.dart';
import 'package:organiza/presentation/basic_pages.dart';
import 'package:organiza/presentation/organiza_theme.dart';

void main() {
  Future<OrganizaStore> pumpPlanning(WidgetTester tester,
      {double width = 1280, bool classic = false}) async {
    tester.view.physicalSize = Size(width, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store =
        OrganizaStore.inMemory(clock: Clock.fixed(DateTime(2026, 9, 15, 10)));
    addTearDown(store.dispose);
    store.saveClassicLayoutPreference(classic);
    store.saveProfile(name: 'Pessoa', incomeInCents: 500000);
    store.addAccount('Conta', 100000);
    store.addTransaction(
      accountId: store.accounts.single.id,
      type: TransactionType.expense,
      amountInCents: 300000,
      description: 'Aluguel',
      category: 'Moradia',
    );
    store.addTask('Revisar orçamento');

    await tester.pumpWidget(MaterialApp(
      theme: OrganizaTheme.dark(),
      home: Scaffold(
        body: ListenableBuilder(
          listenable: store,
          builder: (_, __) => PlanningPage(
            store: store,
            onAdd: () {},
            onDeleteTask: (_) async {},
            onAddBudget: () {},
            onDeleteBudget: (_) {},
            onCancelSalary: (_) {},
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    return store;
  }

  for (final width in [1280.0, 390.0]) {
    testWidgets('organização junta divisão e acompanhamento ($width)',
        (tester) async {
      final store = await pumpPlanning(tester, width: width);

      expect(find.byKey(const Key('plan-hero')), findsOneWidget);
      expect(find.text('Ainda pode gastar no mês'), findsOneWidget);
      // 2.500 + 1.500 + 1.000 de limite, 3.000 gastos: sobram R\$ 2.000,00.
      expect(find.text('R\$ 2.000,00'), findsOneWidget);
      expect(find.text('Divisões da renda (3)'), findsOneWidget);
      // Cada divisão aparece uma vez, já com o acompanhamento do mês.
      expect(find.text('Gasto R\$ 3.000,00 de R\$ 2.500,00'), findsOneWidget);
      expect(find.text('Passou R\$ 500,00'), findsOneWidget);
      expect(find.text('Ainda pode gastar R\$ 1.500,00'), findsOneWidget);
      expect(find.text('Acompanhe o mês'), findsNothing);
      expect(find.text('Revisar orçamento'), findsOneWidget);
      expect(find.text('Limites por categoria (0)'), findsOneWidget);
      expect(find.text('Novo limite'), findsWidgets);

      final preset = find.byKey(const ValueKey('preset-70-20-10'));
      await tester.ensureVisible(preset);
      await tester.tap(preset);
      await tester.pumpAndSettle();
      expect(
        store.salaryAllocationBuckets.map((b) => b.percent).toList(),
        [70, 20, 10],
      );
      // Essenciais 70% = R\$ 3.500,00; sobra R\$ 500,00.
      expect(find.text('Ainda pode gastar R\$ 500,00'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('tarefa marcada na organização vai para o fim', (tester) async {
    final store = await pumpPlanning(tester);
    store.addTask('Pagar conta');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Revisar orçamento'));
    await tester.pumpAndSettle();
    expect(store.tasks.firstWhere((t) => t.title == 'Revisar orçamento').isDone,
        isTrue);
    final done = tester.getTopLeft(find.text('Revisar orçamento')).dy;
    final open = tester.getTopLeft(find.text('Pagar conta')).dy;
    expect(open, lessThan(done));
    expect(find.text('1 pendente'), findsOneWidget);
  });

  testWidgets('layout clássico mantém os três passos', (tester) async {
    await pumpPlanning(tester, classic: true);
    expect(find.text('Quanto entra por mês'), findsOneWidget);
    expect(find.text('Como dividir'), findsOneWidget);
    expect(find.text('Acompanhe o mês'), findsOneWidget);
    expect(find.text('R\$ 5.000,00'), findsOneWidget);
    expect(find.text('Passou R\$ 500,00'), findsOneWidget);
    expect(find.byKey(const Key('plan-hero')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test('modelos prontos só valem com as três divisões padrão', () {
    final store = OrganizaStore.inMemory();
    addTearDown(store.dispose);
    expect(store.canApplySalaryPreset, isTrue);
    expect(() => store.applySalaryPreset(50, 30, 30), throwsArgumentError);
    store.addSalaryAllocationBucket(name: 'Viagem', percent: 0);
    expect(store.canApplySalaryPreset, isFalse);
    expect(() => store.applySalaryPreset(50, 30, 20), throwsArgumentError);
  });
}
