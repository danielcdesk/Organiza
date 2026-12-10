import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organiza/application/organiza_store.dart';
import 'package:organiza/domain/models.dart';
import 'package:organiza/presentation/icon_gallery.dart';
import 'package:organiza/presentation/organiza_theme.dart';

void main() {
  test('toda categoria padrão tem um ícone próprio, não o genérico', () {
    final store = OrganizaStore.inMemory();
    addTearDown(store.dispose);
    final generic = iconGallery['other'];
    for (final category
        in store.financeCategories.where((item) => item.name != 'Outros')) {
      expect(defaultCategoryIcon(category.name), isNot(generic),
          reason: category.name);
    }
  });

  testWidgets('trocar o ícone de uma categoria vale para o app todo',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = OrganizaStore.inMemory();
    addTearDown(store.dispose);
    final pets = store.financeCategories.firstWhere((c) => c.name == 'Pets');

    await tester.pumpWidget(MaterialApp(
      theme: OrganizaTheme.dark(),
      home: ListenableBuilder(
        listenable: store,
        builder: (context, child) => CategoryIconScope(
          categories: store.financeCategories,
          child: child!,
        ),
        child: Builder(
          builder: (context) => Scaffold(
            body: Column(children: [
              const CategoryIcon(name: 'Pets'),
              TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => CategoryIconsDialog(
                    listenable: store,
                    categories: () => store.financeCategories,
                    onChanged: (category, choice) =>
                        store.setFinanceCategoryIcon(category.id,
                            iconKey: choice.iconKey,
                            customIconPath: choice.customIconPath),
                  ),
                ),
                child: const Text('abrir'),
              ),
            ]),
          ),
        ),
      ),
    ));
    expect(find.byIcon(Icons.pets_outlined), findsOneWidget);

    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester
        .ensureVisible(find.byKey(ValueKey('category-icon-${pets.id}')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ValueKey('category-icon-${pets.id}')));
    await tester.pumpAndSettle();
    expect(find.byType(IconPickerDialog), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('icon-option-games')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Concluir'));
    await tester.pumpAndSettle();

    expect(store.financeCategories.firstWhere((c) => c.id == pets.id).iconKey,
        'games');
    expect(find.byIcon(Icons.sports_esports_outlined), findsOneWidget);
    expect(find.byIcon(Icons.pets_outlined), findsNothing);

    store.setFinanceCategoryIcon(pets.id);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.pets_outlined), findsOneWidget);
    expect(() => store.setFinanceCategoryIcon('nada'), throwsArgumentError);
    expect(TransactionType.values, isNotEmpty);
  });
}
