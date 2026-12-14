import 'package:flutter_test/flutter_test.dart';
import 'package:shoe_shop/data/shop_repository.dart';
import 'package:shoe_shop/models/product.dart';
import 'package:shoe_shop/models/shop_user.dart';

void main() {
  group('MemoryShopRepository', () {
    test('customer cannot modify products, manager can', () async {
      final repository = MemoryShopRepository.seeded(user: seededUsers.first);
      addTearDown(repository.close);
      const product = Product(
        id: 'test-shoe',
        name: 'Test Shoe',
        image: 'assets/images/white_sneakers.png',
        price: 100,
        location: 'Minsk',
        reviewCount: 0,
        description: 'A product created by the test.',
      );

      await expectLater(
        repository.addProduct(product, seededUsers.first.id),
        throwsStateError,
      );

      await repository.setUser(seededUsers[1]);
      await repository.addProduct(product, seededUsers[1].id);
      var products = (await repository.watchProducts().first).products;
      expect(products.any((item) => item.id == product.id), isTrue);

      await repository.updateProduct(product.copyWith(price: 125));
      products = (await repository.watchProducts().first).products;
      expect(products.firstWhere((item) => item.id == product.id).price, 125);

      await repository.deleteProduct(product.id);
      products = (await repository.watchProducts().first).products;
      expect(products.any((item) => item.id == product.id), isFalse);
    });

    test('favorites can be created and removed', () async {
      final repository = MemoryShopRepository.seeded();
      addTearDown(repository.close);

      var favorites = await repository.watchFavorites('user').first;
      expect(favorites.productIds, contains('lebron'));

      await repository.setFavorite('user', 'lebron', false);
      favorites = await repository.watchFavorites('user').first;
      expect(favorites.productIds, isNot(contains('lebron')));

      await repository.setFavorite('user', 'boots', true);
      favorites = await repository.watchFavorites('user').first;
      expect(favorites.productIds, contains('boots'));
    });
  });
}
