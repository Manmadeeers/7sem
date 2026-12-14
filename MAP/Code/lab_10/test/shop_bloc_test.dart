import 'package:flutter_test/flutter_test.dart';
import 'package:shoe_shop/bloc/shop_bloc.dart';
import 'package:shoe_shop/data/shop_repository.dart';
import 'package:shoe_shop/services/analytics_service.dart';

void main() {
  group('ShopBloc', () {
    test('loads products, user and favorites from repository streams', () async {
      final repository = MemoryShopRepository.seeded();
      final bloc = ShopBloc(
        repository: repository,
        userId: 'manager-test-user',
        analytics: MemoryAnalyticsService(),
      );
      addTearDown(bloc.close);
      addTearDown(repository.close);

      bloc.add(const ShopStarted());

      final loaded = await bloc.stream
          .where((state) => state is ShopLoadSuccess)
          .cast<ShopLoadSuccess>()
          .first;
      expect(loaded.products, isNotEmpty);
      expect(loaded.currentUser.role.canManageProducts, isTrue);
      expect(loaded.isFavorite('lebron'), isTrue);
    });

    test('updates favorites only in response to an event', () async {
      final repository = MemoryShopRepository.seeded();
      final analytics = MemoryAnalyticsService();
      final bloc = ShopBloc(
        repository: repository,
        userId: 'manager-test-user',
        analytics: analytics,
      );
      addTearDown(bloc.close);
      addTearDown(repository.close);

      bloc.add(const ShopStarted());
      await bloc.stream
          .where((state) => state is ShopLoadSuccess)
          .cast<ShopLoadSuccess>()
          .first;

      bloc.add(const FavoriteToggled('lebron'));
      final result = await bloc.stream
          .where((state) => state is ShopLoadSuccess)
          .cast<ShopLoadSuccess>()
          .firstWhere(
            (state) =>
                state.action == ShopAction.toggleFavorite &&
                state.actionStatus == ShopActionStatus.success,
          );

      expect(result.isFavorite('lebron'), isFalse);
      expect(analytics.events, contains('favorite_changed'));
    });
  });
}
