import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../data/shop_repository.dart';
import '../models/product.dart';
import '../models/shop_user.dart';
import '../services/analytics_service.dart';

part 'shop_event.dart';
part 'shop_state.dart';

class ShopBloc extends Bloc<ShopEvent, ShopState> {
  static const _writeAcknowledgementTimeout = Duration(seconds: 2);

  ShopBloc({
    required ShopRepository repository,
    required String userId,
    required AnalyticsService analytics,
  }) : _repository = repository,
       _userId = userId,
       _analytics = analytics,
       super(const ShopInitial()) {
    on<ShopStarted>(_onStarted);
    on<_ProductsChanged>(_onProductsChanged);
    on<_CurrentUserChanged>(_onCurrentUserChanged);
    on<_FavoritesChanged>(_onFavoritesChanged);
    on<_ShopStreamFailed>(_onStreamFailed);
    on<FavoriteToggled>(_onFavoriteToggled);
    on<ProductAdded>(_onProductAdded);
    on<ProductUpdated>(_onProductUpdated);
    on<ProductDeleted>(_onProductDeleted);
  }

  final ShopRepository _repository;
  final String _userId;
  final AnalyticsService _analytics;
  final List<StreamSubscription<dynamic>> _subscriptions = [];

  List<Product>? _products;
  ShopUser? _currentUser;
  Set<String>? _favoriteProductIds;
  bool _isFromCache = false;
  bool _hasPendingWrites = false;
  int _actionRevision = 0;

  Future<void> _onStarted(ShopStarted event, Emitter<ShopState> emit) async {
    emit(const ShopLoadInProgress());
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    _subscriptions.clear();

    _subscriptions.add(
      _repository.watchProducts().listen(
        (update) => add(_ProductsChanged(update)),
        onError: (Object error) => add(_ShopStreamFailed(error)),
      ),
    );
    _subscriptions.add(
      _repository.watchUser(_userId).listen(
        (user) => add(_CurrentUserChanged(user)),
        onError: (Object error) => add(_ShopStreamFailed(error)),
      ),
    );
    _subscriptions.add(
      _repository.watchFavorites(_userId).listen(
        (update) => add(_FavoritesChanged(update)),
        onError: (Object error) => add(_ShopStreamFailed(error)),
      ),
    );
  }

  void _onProductsChanged(_ProductsChanged event, Emitter<ShopState> emit) {
    _products = event.update.products;
    _isFromCache = event.update.isFromCache;
    _hasPendingWrites = event.update.hasPendingWrites;
    _emitSnapshotWhenReady(emit);
  }

  void _onCurrentUserChanged(
    _CurrentUserChanged event,
    Emitter<ShopState> emit,
  ) {
    _currentUser = event.user;
    _emitSnapshotWhenReady(emit);
  }

  void _onFavoritesChanged(
    _FavoritesChanged event,
    Emitter<ShopState> emit,
  ) {
    _favoriteProductIds = event.update.productIds;
    _isFromCache = _isFromCache || event.update.isFromCache;
    _hasPendingWrites =
        _hasPendingWrites || event.update.hasPendingWrites;
    _emitSnapshotWhenReady(emit);
  }

  void _onStreamFailed(_ShopStreamFailed event, Emitter<ShopState> emit) {
    emit(ShopLoadFailure(_errorMessage(event.error)));
  }

  void _emitSnapshotWhenReady(Emitter<ShopState> emit) {
    if (_products == null ||
        _currentUser == null ||
        _favoriteProductIds == null) {
      return;
    }
    final previous = state;
    emit(
      _snapshot(
        actionStatus: previous is ShopLoadSuccess
            ? previous.actionStatus
            : ShopActionStatus.idle,
        action: previous is ShopLoadSuccess ? previous.action : null,
        actionMessage: previous is ShopLoadSuccess
            ? previous.actionMessage
            : null,
      ),
    );
  }

  Future<void> _onFavoriteToggled(
    FavoriteToggled event,
    Emitter<ShopState> emit,
  ) async {
    final current = state;
    if (current is! ShopLoadSuccess) return;
    final newValue = !current.isFavorite(event.productId);
    await _runAction(
      emit,
      action: ShopAction.toggleFavorite,
      operation: () => _repository.setFavorite(
        _userId,
        event.productId,
        newValue,
      ),
      successMessage: 'Favorites updated.',
      analyticsEvent: 'favorite_changed',
      analyticsParameters: {
        'product_id': event.productId,
        'favorite': newValue ? 1 : 0,
      },
    );
  }

  Future<void> _onProductAdded(
    ProductAdded event,
    Emitter<ShopState> emit,
  ) async {
    await _runAction(
      emit,
      action: ShopAction.addProduct,
      operation: () => _repository.addProduct(event.product, _userId),
      successMessage: '${event.product.name} created.',
      analyticsEvent: 'product_created',
      analyticsParameters: {'product_id': event.product.id},
    );
  }

  Future<void> _onProductUpdated(
    ProductUpdated event,
    Emitter<ShopState> emit,
  ) async {
    await _runAction(
      emit,
      action: ShopAction.updateProduct,
      operation: () => _repository.updateProduct(event.product),
      successMessage: '${event.product.name} updated.',
      analyticsEvent: 'product_updated',
      analyticsParameters: {'product_id': event.product.id},
    );
  }

  Future<void> _onProductDeleted(
    ProductDeleted event,
    Emitter<ShopState> emit,
  ) async {
    await _runAction(
      emit,
      action: ShopAction.deleteProduct,
      operation: () => _repository.deleteProduct(event.productId),
      successMessage: 'Product deleted.',
      analyticsEvent: 'product_deleted',
      analyticsParameters: {'product_id': event.productId},
    );
  }

  Future<void> _runAction(
    Emitter<ShopState> emit, {
    required ShopAction action,
    required Future<void> Function() operation,
    required String successMessage,
    required String analyticsEvent,
    required Map<String, Object> analyticsParameters,
  }) async {
    final current = state;
    if (current is! ShopLoadSuccess) return;

    emit(
      current.copyWith(
        actionStatus: ShopActionStatus.inProgress,
        action: action,
        actionRevision: ++_actionRevision,
      ),
    );

    try {
      var waitingForSync = false;
      try {
        // Firestore applies writes to its local cache immediately, but the
        // returned Future completes only after the backend acknowledges the
        // write. Stop waiting after the local write has had time to reach the
        // snapshot listeners so offline CRUD does not block the UI forever.
        await operation().timeout(_writeAcknowledgementTimeout);
      } on TimeoutException {
        waitingForSync = true;
      }
      await _analytics.log(analyticsEvent, analyticsParameters);
      final latest = state is ShopLoadSuccess
          ? state as ShopLoadSuccess
          : current;
      emit(
        latest.copyWith(
          actionStatus: ShopActionStatus.success,
          action: action,
          actionMessage: waitingForSync
              ? '$successMessage Waiting for Firebase synchronization.'
              : successMessage,
          actionRevision: ++_actionRevision,
        ),
      );
    } catch (error) {
      final latest = state is ShopLoadSuccess
          ? state as ShopLoadSuccess
          : current;
      emit(
        latest.copyWith(
          actionStatus: ShopActionStatus.failure,
          action: action,
          actionMessage: _errorMessage(error),
          actionRevision: ++_actionRevision,
        ),
      );
    }
  }

  ShopLoadSuccess _snapshot({
    ShopActionStatus actionStatus = ShopActionStatus.idle,
    ShopAction? action,
    String? actionMessage,
  }) {
    return ShopLoadSuccess(
      products: _products!,
      currentUser: _currentUser!,
      favoriteProductIds: _favoriteProductIds!,
      isFromCache: _isFromCache,
      hasPendingWrites: _hasPendingWrites,
      actionStatus: actionStatus,
      action: action,
      actionMessage: actionMessage,
      actionRevision: ++_actionRevision,
    );
  }

  String _errorMessage(Object error) {
    if (error is StateError) return error.message;
    return 'Operation failed: $error';
  }

  @override
  Future<void> close() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    return super.close();
  }
}
