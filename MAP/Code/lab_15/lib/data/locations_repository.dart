import 'dart:convert';

import 'package:hive_flutter/hive_flutter.dart';

import 'location.dart';
import 'locations_api.dart';

class LocationsRepository {
  LocationsRepository(this.api, this.box);

  final LocationsApi api;
  final Box<String> box;

  Future<List<LaunchLocation>> list() async {
    final items = await api.list();
    await box.putAll({
      'updated': DateTime.now().toIso8601String(),
      'catalog': jsonEncode(items.map((item) => item.json).toList()),
    });
    return items;
  }

  Future<LaunchLocation> detail(int id) async {
    final item = await api.detail(id);
    await box.put('detail/$id', jsonEncode(item.json));
    return item;
  }

  DateTime? get updated => DateTime.tryParse(box.get('updated') ?? '');

  List<LaunchLocation>? cachedList() {
    final raw = box.get('catalog');
    if (raw == null) return null;
    return (jsonDecode(raw) as List)
        .map((item) => LaunchLocation.fromJson(item))
        .toList();
  }

  // У списка уже есть основные характеристики, даже при первом открытии офлайн.
  LaunchLocation cachedDetail(LaunchLocation item) {
    final raw = box.get('detail/${item.id}');
    return raw == null ? item : LaunchLocation.fromJson(jsonDecode(raw));
  }

  List<LaunchLocation> favorites() => [
    for (final key in box.keys.whereType<String>())
      if (key.startsWith('favorite/'))
        LaunchLocation.fromJson(jsonDecode(box.get(key)!)),
  ];

  Future<void> setFavorite(LaunchLocation item, bool selected) {
    final key = 'favorite/${item.id}';
    return selected ? box.put(key, jsonEncode(item.json)) : box.delete(key);
  }
}
