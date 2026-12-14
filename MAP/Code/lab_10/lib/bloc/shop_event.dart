part of 'shop_bloc.dart';

sealed class ShopEvent extends Equatable {
  const ShopEvent();

  @override
  List<Object?> get props => const [];
}

final class ShopStarted extends ShopEvent {
  const ShopStarted();
}

final class FavoriteToggled extends ShopEvent {
  const FavoriteToggled(this.productId);
  final String productId;

  @override
  List<Object> get props => [productId];
}

final class ProductAdded extends ShopEvent {
  const ProductAdded(this.product);
  final Product product;

  @override
  List<Object> get props => [product];
}

final class ProductUpdated extends ShopEvent {
  const ProductUpdated(this.product);
  final Product product;

  @override
  List<Object> get props => [product];
}

final class ProductDeleted extends ShopEvent {
  const ProductDeleted(this.productId);
  final String productId;

  @override
  List<Object> get props => [productId];
}

final class _ProductsChanged extends ShopEvent {
  const _ProductsChanged(this.update);
  final ProductsUpdate update;
}

final class _CurrentUserChanged extends ShopEvent {
  const _CurrentUserChanged(this.user);
  final ShopUser user;
}

final class _FavoritesChanged extends ShopEvent {
  const _FavoritesChanged(this.update);
  final FavoritesUpdate update;
}

final class _ShopStreamFailed extends ShopEvent {
  const _ShopStreamFailed(this.error);
  final Object error;
}
