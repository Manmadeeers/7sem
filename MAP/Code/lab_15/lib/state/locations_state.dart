import 'package:flutter/foundation.dart';

import '../data/location.dart';
import '../data/locations_api.dart';
import '../data/locations_repository.dart';

enum LoadStatus { initial, loading, success, error, cached }

class LoadState<T> extends ChangeNotifier {
  LoadState(this._fetch, this._readCache);

  final Future<T> Function() _fetch;
  final T? Function() _readCache;
  LoadStatus status = LoadStatus.initial;
  T? data;
  String message = '';
  bool cacheChecked = false;
  bool _disposed = false;

  Future<void> load() async {
    if (status == LoadStatus.loading) return;
    cacheChecked = false;
    status = LoadStatus.loading;
    notifyListeners();
    try {
      data = await _fetch();
      status = LoadStatus.success;
    } catch (error) {
      message = error is LoadFailure
          ? error.message
          : 'Не удалось сохранить данные.';
      status = LoadStatus.error;
    }
    if (!_disposed) notifyListeners();
  }

  void showCache() {
    cacheChecked = true;
    try {
      data = _readCache();
      status = data == null ? LoadStatus.error : LoadStatus.cached;
      if (data == null) message = 'Сохранённых данных нет';
    } catch (_) {
      message = 'Не удалось прочитать сохранённые данные.';
      status = LoadStatus.error;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class CatalogState extends LoadState<List<LaunchLocation>> {
  CatalogState(this.repository)
    : super(repository.list, repository.cachedList) {
    for (final item in repository.favorites()) {
      _favorites[item.id] = item;
    }
  }

  final LocationsRepository repository;
  final _favorites = <int, LaunchLocation>{};

  DateTime? get updated => repository.updated;
  bool isFavorite(int id) => _favorites.containsKey(id);
  List<LaunchLocation> get favorites => _favorites.values.toList();

  Future<bool> toggle(LaunchLocation item) async {
    final selected = !isFavorite(item.id);
    try {
      await repository.setFavorite(item, selected);
    } catch (_) {
      return false;
    }
    if (selected) {
      _favorites[item.id] = item;
    } else {
      _favorites.remove(item.id);
    }
    notifyListeners();
    return true;
  }

  LoadState<LaunchLocation> details(LaunchLocation item) => LoadState(
    () => repository.detail(item.id),
    () => repository.cachedDetail(item),
  );
}
