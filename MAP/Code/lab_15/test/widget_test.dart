import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:launch_locations/data/locations_api.dart';
import 'package:launch_locations/data/locations_repository.dart';
import 'package:launch_locations/main.dart';
import 'package:launch_locations/state/locations_state.dart';

const place = {
  'id': 42,
  'name': 'Байконур',
  'country': {'name': 'Казахстан'},
  'active': true,
  'description': null,
  'total_launch_count': 123,
};

http.Response response(Object data) =>
    http.Response.bytes(utf8.encode(jsonEncode(data)), 200);

// В виджет-тестах нет реального дискового ввода-вывода в виртуальном времени.
class MemoryBox extends Fake implements Box<String> {
  final _entries = <dynamic, String>{};

  @override
  Iterable<dynamic> get keys => _entries.keys;
  @override
  String? get(dynamic key, {String? defaultValue}) =>
      _entries[key] ?? defaultValue;
  @override
  Future<void> putAll(Map<dynamic, String> entries) async =>
      _entries.addAll(entries);
  @override
  Future<void> put(dynamic key, String value) async => _entries[key] = value;
  @override
  Future<void> delete(dynamic key) async => _entries.remove(key);
}

void main() {
  late Directory dir;
  late Box<String> box;
  late LocationsRepository repository;
  late Future<http.Response> Function(http.Request) handler;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('lab15_');
    Hive.init(dir.path);
    box = await Hive.openBox<String>('locations');
    handler = (request) async {
      if (request.url.path.endsWith('/42/')) {
        return response({
          ...place,
          'pads': [
            {'name': 'Площадка №1'},
          ],
        });
      }
      return response({
        'results': [place],
        'next': null,
      });
    };
    repository = LocationsRepository(
      LocationsApi(MockClient((request) => handler(request))),
      box,
    );
  });

  tearDown(() async {
    await box.close();
    await dir.delete(recursive: true);
  });

  test('Ошибки завершают загрузку и различаются по причине', () async {
    final catalog = CatalogState(repository);
    for (final (Future<http.Response> Function() reply, String expected) in [
      (() async => throw const SocketException('DNS'), 'Нет подключения'),
      (() async => throw TimeoutException('timeout'), 'Время ожидания'),
      (() async => http.Response('', 404), 'HTTP 404'),
      (() async => http.Response('', 503), 'Ошибка сервера'),
      (() async => http.Response('', 429), 'Лимит'),
      (() async => http.Response('', 200), 'пустой ответ'),
      (() async => http.Response('{', 200), 'JSON'),
      (() async => response({'results': []}), 'пуст'),
      (
        () async => response({
          'results': [{}],
        }),
        'формат',
      ),
    ]) {
      handler = (_) => reply();
      await catalog.load();
      expect(catalog.status, LoadStatus.error);
      expect(catalog.message, contains(expected));
    }
    catalog.showCache();
    expect(catalog.message, 'Сохранённых данных нет');
  });

  test('Таймер прерывает зависший запрос', () async {
    final api = LocationsApi(
      MockClient((_) => Completer<http.Response>().future),
      timeout: const Duration(milliseconds: 5),
    );
    await expectLater(
      api.list(),
      throwsA(
        isA<LoadFailure>().having(
          (error) => error.message,
          'причина',
          contains('Время ожидания'),
        ),
      ),
    );
  });

  test(
    'После перезапуска доступны кэш, подробности и избранное без сети',
    () async {
      final catalog = CatalogState(repository);
      await catalog.load();
      final item = catalog.data!.single;
      expect(item.country, 'Казахстан');
      expect(item.description, '—');
      await catalog.toggle(item);
      await repository.setFavorite(item, true);
      await catalog.details(item).load();

      await box.close();
      box = await Hive.openBox<String>('locations');
      handler = (_) async => throw const SocketException('offline');
      final offline = CatalogState(LocationsRepository(repository.api, box));
      await offline.load();
      expect(offline.status, LoadStatus.error);
      offline.showCache();
      expect(offline.status, LoadStatus.cached);
      expect(offline.updated, isNotNull);
      expect(offline.favorites.single.id, 42);
      final detail = offline.details(offline.data!.single);
      await detail.load();
      detail.showCache();
      expect(detail.data!.pads, ['Площадка №1']);
      await offline.toggle(item);
      expect(offline.favorites, isEmpty);
      await offline.toggle(item);
      expect(offline.repository.favorites().single.id, 42);
    },
  );

  testWidgets('Поиск сохраняется после возврата, избранное синхронизируется', (
    tester,
  ) async {
    repository = LocationsRepository(repository.api, MemoryBox());
    var calls = 0;
    handler = (request) async {
      calls++;
      if (request.url.path.endsWith('/42/')) return response(place);
      return response({
        'results': [
          place,
          {'id': 1, 'name': 'Другое место'},
        ],
      });
    };
    await tester.pumpWidget(LaunchApp(repository));
    await tester.pumpAndSettle();
    expect(find.text('Другое место'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Бай');
    await tester.pumpAndSettle();
    expect(find.text('Другое место'), findsNothing);
    await tester.tap(find.text('Байконур'));
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
    expect(find.text('123'), findsOneWidget);
    await tester.tap(find.byTooltip('Добавить в избранное'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Другое место'), findsNothing);
    expect(find.byTooltip('Убрать из избранного'), findsOneWidget);
    expect(calls, 2);
    await tester.tap(find.text('Избранное'));
    await tester.pumpAndSettle();
    expect(find.text('Байконур'), findsOneWidget);
  });

  testWidgets('Переход к сохранённому списку и повторная загрузка', (
    tester,
  ) async {
    repository = LocationsRepository(repository.api, MemoryBox());
    await repository.list();
    handler = (_) async => http.Response('', 500);
    await tester.pumpWidget(LaunchApp(repository));
    await tester.pumpAndSettle();
    expect(find.textContaining('HTTP 500'), findsOneWidget);
    await tester.tap(find.text('Открыть сохранённые данные'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Сервис недоступен'), findsOneWidget);
    expect(find.text('Байконур'), findsOneWidget);
    await tester.tap(find.byTooltip('Повторить'));
    await tester.pumpAndSettle();
    expect(find.text('Повторить'), findsOneWidget);
  });
}
