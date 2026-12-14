import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shoe_shop/data/auth_repository.dart';
import 'package:shoe_shop/data/config_repository.dart';
import 'package:shoe_shop/data/messaging_repository.dart';
import 'package:shoe_shop/data/presence_repository.dart';
import 'package:shoe_shop/data/shop_repository.dart';
import 'package:shoe_shop/main.dart';
import 'package:shoe_shop/models/product.dart';
import 'package:shoe_shop/services/analytics_service.dart';

Widget testApp() {
  return ShoeShopApp(
    authRepository: MemoryAuthRepository(
      initialAccount: MemoryAuthRepository.manager,
    ),
    shopRepository: MemoryShopRepository.seeded(),
    configRepository: const MemoryConfigRepository(),
    presenceRepository: MemoryPresenceRepository(),
    messagingRepository: const MemoryMessagingRepository(),
    analyticsService: MemoryAnalyticsService(),
  );
}

void main() {
  testWidgets('authenticated manager can open product management', (
    tester,
  ) async {
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.lock), findsNothing);
    expect(find.byKey(const ValueKey('profile-button')), findsOneWidget);
    expect(find.text('Explore'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Selected product is passed to details', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();

    for (final product in catalogProducts) {
      final card = find.byKey(ValueKey('product-${product.id}'));
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      await tester.tap(card);
      await tester.pumpAndSettle();

      final name = tester.widget<Text>(
        find.byKey(const ValueKey('detail-product-name')),
      );
      final price = tester.widget<Text>(
        find.byKey(const ValueKey('detail-product-price')),
      );
      expect(name.data, product.name);
      expect(price.data, product.formattedPrice);

      await tester.tap(find.byKey(const ValueKey('detail-back')));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('Gallery and navigation results work', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('promo-details')));
    await tester.pumpAndSettle();

    final galleryFinder = find.byKey(const ValueKey('product-pages'));
    await tester.drag(galleryFinder, const Offset(-300, 0));
    await tester.pumpAndSettle();
    var gallery = tester.widget<PageView>(galleryFinder);
    expect(gallery.controller!.page, closeTo(1, .01));

    await tester.tap(find.byKey(const ValueKey('photo-thumbnail-2')));
    await tester.pumpAndSettle();
    gallery = tester.widget<PageView>(galleryFinder);
    expect(gallery.controller!.page, closeTo(2, .01));

    final sizeButton = find.byKey(const ValueKey('detail-size-40'));
    await tester.ensureVisible(sizeButton);
    await tester.tap(sizeButton);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('confirm-size')));
    await tester.pumpAndSettle();

    await tester.pump(const Duration(seconds: 5));
    final buyButton = find.byKey(const ValueKey('buy-now'));
    await tester.ensureVisible(buyButton);
    await tester.pumpAndSettle();
    await tester.tap(buyButton);
    await tester.pumpAndSettle();
    expect(find.text('Checkout'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('confirm-purchase')));
    await tester.pumpAndSettle();
    expect(
      find.text('Purchase confirmed: Nike Lebron, size 40.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
