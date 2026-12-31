import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:shoe_shop/bloc/shop_bloc.dart';
import 'package:shoe_shop/data/shop_repository.dart';
import 'package:shoe_shop/models/product.dart';
import 'package:shoe_shop/models/shop_user.dart';
import 'package:shoe_shop/services/analytics_service.dart';

class MockAnalytics extends Mock implements AnalyticsService {
  @override
  Future<void> log(String? name, [Map<String, Object>? parameters]) =>
      super.noSuchMethod(
            Invocation.method(#log, [name, parameters]),
            returnValue: Future<void>.value(),
          )
          as Future<void>;
}

void main() {
  late MockAnalytics analytics;
  late ShopBloc bloc;

  Future<void> start(UserRole role) async {
    final user = seededUsers.firstWhere((user) => user.role == role);
    final repository = MemoryShopRepository.seeded(user: user);
    analytics = MockAnalytics();
    when(analytics.log(any, any)).thenAnswer((_) async {});
    bloc = ShopBloc(
      repository: repository,
      userId: user.id,
      analytics: analytics,
    );
    addTearDown(repository.close);
    addTearDown(bloc.close);
    bloc.add(const ShopStarted());
    await bloc.stream.firstWhere((state) => state is ShopLoadSuccess);
  }

  Future<ShopLoadSuccess> perform(
    ShopEvent event,
    bool Function(ShopLoadSuccess) matches,
  ) {
    final result = bloc.stream
        .where((state) => state is ShopLoadSuccess)
        .cast<ShopLoadSuccess>()
        .firstWhere(
          (state) =>
              state.actionStatus == ShopActionStatus.failure ||
              (state.actionStatus == ShopActionStatus.success &&
                  matches(state)),
        );
    bloc.add(event);
    return result;
  }

  final shoe = catalogProducts.first;

  test('adding a favorite records the product and selection', () async {
    await start(UserRole.customer);
    final result = await perform(
      FavoriteToggled(shoe.id),
      (s) => s.isFavorite(shoe.id),
    );
    expect(result.isFavorite(shoe.id), isTrue);
    verify(
      analytics.log('favorite_changed', {'product_id': shoe.id, 'favorite': 1}),
    ).called(1);
  });

  test('administrator creates a product and logs its new ID', () async {
    await start(UserRole.admin);
    final product = shoe.copyWith(id: 'new-shoe', name: 'New shoe');
    final result = await perform(
      ProductAdded(product),
      (s) => s.products.contains(product),
    );
    expect(result.products, contains(product));
    verify(
      analytics.log('product_created', {'product_id': product.id}),
    ).called(1);
  });

  test('manager changes the price without duplicating the product', () async {
    await start(UserRole.manager);
    final updated = shoe.copyWith(price: shoe.price + 10);
    final result = await perform(
      ProductUpdated(updated),
      (s) => s.products.contains(updated),
    );
    expect(result.products.singleWhere((item) => item.id == shoe.id), updated);
    verify(analytics.log('product_updated', {'product_id': shoe.id})).called(1);
  });

  test('deleting a product also clears its favorite entry', () async {
    await start(UserRole.admin);
    final result = await perform(
      const ProductDeleted('lebron'),
      (s) =>
          !s.isFavorite('lebron') &&
          !s.products.any((item) => item.id == 'lebron'),
    );
    expect(result.products.map((item) => item.id), isNot(contains('lebron')));
    expect(result.isFavorite('lebron'), isFalse);
    verify(
      analytics.log('product_deleted', {'product_id': 'lebron'}),
    ).called(1);
  });

  test('denied deletion keeps the catalog and emits no analytics', () async {
    await start(UserRole.customer);
    final result = await perform(ProductDeleted(shoe.id), (s) => true);
    expect(result.actionStatus, ShopActionStatus.failure);
    expect(result.products, contains(shoe));
    verifyZeroInteractions(analytics);
  });
}
