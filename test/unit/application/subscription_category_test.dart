import 'package:flutter_test/flutter_test.dart';
import 'package:organiza/application/organiza_store.dart';
import 'package:organiza/domain/models.dart';

void main() {
  List<String> subscriptionOptions(OrganizaStore store) {
    final category = store.financeCategories.firstWhere((item) =>
        item.type == TransactionType.expense && item.name == 'Assinaturas');
    return store.financeSubcategories
        .where((item) => item.categoryId == category.id)
        .map((item) => item.name)
        .toList();
  }

  test('despesas têm a categoria Assinaturas', () {
    final store = OrganizaStore.inMemory();
    addTearDown(store.dispose);

    expect(
      store.financeCategories.where((item) =>
          item.type == TransactionType.expense && item.name == 'Assinaturas'),
      hasLength(1),
    );
    expect(subscriptionOptions(store), isEmpty);
  });

  test('cada assinatura vira subcategoria e acompanha as mudanças', () {
    final store = OrganizaStore.inMemory();
    addTearDown(store.dispose);
    store.addSubscription(
        name: 'Netflix',
        amountInCents: 5590,
        billingDay: 12,
        category: 'Lazer');
    store.addSubscription(
        name: 'Spotify', amountInCents: 2190, billingDay: 5, category: 'Lazer');

    expect(subscriptionOptions(store), ['Netflix', 'Spotify']);

    final netflix =
        store.subscriptions.firstWhere((item) => item.name == 'Netflix');
    store.updateSubscription(
      id: netflix.id,
      name: 'Netflix Premium',
      amountInCents: 5590,
      billingDay: 12,
      category: 'Lazer',
    );
    expect(subscriptionOptions(store), ['Netflix Premium', 'Spotify']);

    store.deleteSubscription(netflix.id);
    expect(subscriptionOptions(store), ['Spotify']);
  });

  test('assinatura pausada continua na lista', () {
    final store = OrganizaStore.inMemory();
    addTearDown(store.dispose);
    store.addSubscription(
        name: 'Disney+', amountInCents: 4390, billingDay: 3, category: 'Lazer');
    store.setSubscriptionActive(store.subscriptions.single.id, false);

    expect(subscriptionOptions(store), ['Disney+']);
  });

  test('nome que já é subcategoria não se repete', () {
    final category = FinanceCategory(
      id: 'cat',
      name: 'Assinaturas',
      type: TransactionType.expense,
      createdAt: DateTime(2026),
    );
    final existing = FinanceSubcategory(
      id: 'sub',
      categoryId: 'cat',
      name: 'netflix',
      createdAt: DateTime(2026),
    );
    final result = OrganizaStore.withSubscriptionSubcategories(
      [category],
      [existing],
      [
        Subscription(
          id: '1',
          name: 'Netflix',
          amountInCents: 5590,
          billingDay: 12,
          category: 'Lazer',
          createdAt: DateTime(2026),
        ),
        Subscription(
          id: '2',
          name: 'Spotify',
          amountInCents: 2190,
          billingDay: 5,
          category: 'Lazer',
          createdAt: DateTime(2026),
        ),
      ],
    );

    expect(result.map((item) => item.name), ['netflix', 'Spotify']);
  });

  test('sem a categoria Assinaturas nada é acrescentado', () {
    final result = OrganizaStore.withSubscriptionSubcategories(
      const [],
      const [],
      [
        Subscription(
          id: '1',
          name: 'Netflix',
          amountInCents: 5590,
          billingDay: 12,
          category: 'Lazer',
          createdAt: DateTime(2026),
        ),
      ],
    );
    expect(result, isEmpty);
  });
}
