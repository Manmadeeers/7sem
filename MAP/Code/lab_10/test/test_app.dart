import 'package:flutter_test/flutter_test.dart';
import 'package:shoe_shop/data/auth_repository.dart';
import 'package:shoe_shop/data/config_repository.dart';
import 'package:shoe_shop/data/messaging_repository.dart';
import 'package:shoe_shop/data/presence_repository.dart';
import 'package:shoe_shop/data/shop_repository.dart';
import 'package:shoe_shop/main.dart';
import 'package:shoe_shop/models/shop_user.dart';
import 'package:shoe_shop/services/analytics_service.dart';

ShoeShopApp testApp({
  AuthAccount? account = MemoryAuthRepository.manager,
  UserRole role = UserRole.manager,
}) {
  final auth = MemoryAuthRepository(initialAccount: account);
  final user = account ?? MemoryAuthRepository.manager;
  final shop = MemoryShopRepository.seeded(
    user: ShopUser(
      id: user.id,
      name: user.displayName,
      email: user.email,
      role: role,
    ),
  );
  addTearDown(auth.close);
  addTearDown(shop.close);
  return ShoeShopApp(
    authRepository: auth,
    shopRepository: shop,
    configRepository: const MemoryConfigRepository(),
    presenceRepository: MemoryPresenceRepository(),
    messagingRepository: const MemoryMessagingRepository(),
    analyticsService: MemoryAnalyticsService(),
  );
}
