import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/product.dart';
import '../models/shop_user.dart';

class ProductsUpdate {
  const ProductsUpdate({
    required this.products,
    this.isFromCache = false,
    this.hasPendingWrites = false,
  });

  final List<Product> products;
  final bool isFromCache;
  final bool hasPendingWrites;
}

class FavoritesUpdate {
  const FavoritesUpdate({
    required this.productIds,
    this.isFromCache = false,
    this.hasPendingWrites = false,
  });

  final Set<String> productIds;
  final bool isFromCache;
  final bool hasPendingWrites;
}

abstract class ShopRepository {
  Stream<ProductsUpdate> watchProducts();
  Stream<ShopUser> watchUser(String userId);
  Stream<FavoritesUpdate> watchFavorites(String userId);

  Future<void> setFavorite(
    String userId,
    String productId,
    bool favorite,
  );
  Future<void> addProduct(Product product, String userId);
  Future<void> updateProduct(Product product);
  Future<void> deleteProduct(String productId);
}

class FirestoreShopRepository implements ShopRepository {
  FirestoreShopRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  @override
  Stream<ProductsUpdate> watchProducts() {
    return _firestore
        .collection('products')
        .orderBy('name')
        .snapshots(includeMetadataChanges: true)
        .map(
          (snapshot) => ProductsUpdate(
            products: snapshot.docs
                .map((document) => Product.fromFirestore(document.id, document.data()))
                .toList(growable: false),
            isFromCache: snapshot.metadata.isFromCache,
            hasPendingWrites: snapshot.metadata.hasPendingWrites,
          ),
        );
  }

  @override
  Stream<ShopUser> watchUser(String userId) {
    return _firestore.collection('users').doc(userId).snapshots().map((document) {
      final data = document.data();
      if (data == null) {
        throw StateError('The Firestore profile for this user does not exist.');
      }
      return ShopUser.fromFirestore(document.id, data);
    });
  }

  @override
  Stream<FavoritesUpdate> watchFavorites(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('favorites')
        .snapshots(includeMetadataChanges: true)
        .map(
          (snapshot) => FavoritesUpdate(
            productIds: snapshot.docs.map((document) => document.id).toSet(),
            isFromCache: snapshot.metadata.isFromCache,
            hasPendingWrites: snapshot.metadata.hasPendingWrites,
          ),
        );
  }

  @override
  Future<void> setFavorite(
    String userId,
    String productId,
    bool favorite,
  ) async {
    final reference = _firestore
        .collection('users')
        .doc(userId)
        .collection('favorites')
        .doc(productId);

    if (favorite) {
      await reference.set({
        'productId': productId,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } else {
      await reference.delete();
    }
  }

  @override
  Future<void> addProduct(Product product, String userId) {
    return _firestore.collection('products').doc(product.id).set({
      ...product.toFirestore(),
      'createdBy': userId,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> updateProduct(Product product) {
    return _firestore.collection('products').doc(product.id).update({
      ...product.toFirestore(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> deleteProduct(String productId) {
    return _firestore.collection('products').doc(productId).delete();
  }
}

class MemoryShopRepository implements ShopRepository {
  MemoryShopRepository.seeded({ShopUser? user})
    : _products = List<Product>.of(catalogProducts),
      _user = user ?? seededUsers[1],
      _favorites = {'lebron'};

  final List<Product> _products;
  ShopUser _user;
  final Set<String> _favorites;
  final _productsController = StreamController<ProductsUpdate>.broadcast();
  final _userController = StreamController<ShopUser>.broadcast();
  final _favoritesController = StreamController<FavoritesUpdate>.broadcast();

  Stream<T> _withInitial<T>(T value, Stream<T> changes) async* {
    yield value;
    yield* changes;
  }

  @override
  Stream<ProductsUpdate> watchProducts() => _withInitial(
    ProductsUpdate(products: List.unmodifiable(_products)),
    _productsController.stream,
  );

  @override
  Stream<ShopUser> watchUser(String userId) =>
      _withInitial(_user, _userController.stream);

  @override
  Stream<FavoritesUpdate> watchFavorites(String userId) => _withInitial(
    FavoritesUpdate(productIds: Set.unmodifiable(_favorites)),
    _favoritesController.stream,
  );

  void _emitProducts() {
    _productsController.add(
      ProductsUpdate(products: List.unmodifiable(_products)),
    );
  }

  void _emitFavorites() {
    _favoritesController.add(
      FavoritesUpdate(productIds: Set.unmodifiable(_favorites)),
    );
  }

  void _checkManagePermission() {
    if (!_user.role.canManageProducts) {
      throw StateError('Only a manager or administrator can change products.');
    }
  }

  @override
  Future<void> setFavorite(
    String userId,
    String productId,
    bool favorite,
  ) async {
    if (favorite) {
      _favorites.add(productId);
    } else {
      _favorites.remove(productId);
    }
    _emitFavorites();
  }

  @override
  Future<void> addProduct(Product product, String userId) async {
    _checkManagePermission();
    _products.add(product);
    _products.sort((a, b) => a.name.compareTo(b.name));
    _emitProducts();
  }

  @override
  Future<void> updateProduct(Product product) async {
    _checkManagePermission();
    final index = _products.indexWhere((item) => item.id == product.id);
    if (index >= 0) _products[index] = product;
    _emitProducts();
  }

  @override
  Future<void> deleteProduct(String productId) async {
    _checkManagePermission();
    _products.removeWhere((product) => product.id == productId);
    _favorites.remove(productId);
    _emitProducts();
    _emitFavorites();
  }

  Future<void> setUser(ShopUser user) async {
    _user = user;
    _userController.add(user);
  }

  Future<void> close() async {
    await _productsController.close();
    await _userController.close();
    await _favoritesController.close();
  }
}
