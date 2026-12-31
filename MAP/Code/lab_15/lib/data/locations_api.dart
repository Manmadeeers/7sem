import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'location.dart';

class LoadFailure implements Exception {
  const LoadFailure(this.message);
  final String message;
}

class LocationsApi {
  LocationsApi(this.client, {this.timeout = const Duration(seconds: 15)});

  final http.Client client;
  final Duration timeout;
  static const _base = 'https://ll.thespacedevs.com/2.3.0/locations/';

  Future<Json> _get(Uri uri) async {
    final response = await client.get(uri).timeout(timeout);
    final code = response.statusCode;
    if (code == 429) {
      throw const LoadFailure(
        'Лимит запросов исчерпан (HTTP 429). Повторите позже.',
      );
    }
    if (code >= 500) {
      throw LoadFailure('Ошибка сервера (HTTP $code). Попробуйте позже.');
    }
    if (code >= 400) {
      throw LoadFailure('Запрос отклонён (HTTP $code).');
    }
    if (code < 200 || code >= 300) {
      throw LoadFailure('Неожиданный ответ сервера (HTTP $code).');
    }
    final body = utf8.decode(response.bodyBytes).trim();
    if (body.isEmpty) throw const LoadFailure('Сервер вернул пустой ответ.');
    final data = jsonDecode(body) as Json?;
    if (data == null || data.isEmpty) {
      throw const LoadFailure('Сервер вернул пустой ответ.');
    }
    return data;
  }

  Future<T> _request<T>(Future<T> Function() read) async {
    try {
      return await read();
    } on TimeoutException {
      throw const LoadFailure('Время ожидания ответа истекло.');
    } on SocketException {
      throw const LoadFailure('Нет подключения к интернету.');
    } on http.ClientException {
      throw const LoadFailure('Не удалось подключиться к сервису.');
    } on FormatException {
      throw const LoadFailure('Не удалось прочитать JSON сервера.');
    } on TypeError {
      throw const LoadFailure('Неверный формат данных сервера.');
    }
  }

  Future<List<LaunchLocation>> list() => _request(() async {
    final locations = <LaunchLocation>[];
    Uri? page = Uri.parse('$_base?limit=100');
    while (page != null) {
      final data = await _get(page);
      final results = data['results'] as List?;
      if (results == null || results.isEmpty) {
        throw const LoadFailure('Список мест запуска пуст.');
      }
      locations.addAll(results.map((item) => LaunchLocation.fromJson(item)));
      final next = data['next'] as String?;
      page = next == null ? null : Uri.parse(next);
      if (page != null &&
          (!page.toString().startsWith(_base) ||
              locations.length >= (data['count'] as int))) {
        throw const FormatException();
      }
    }
    return locations;
  });

  Future<LaunchLocation> detail(int id) => _request(() async {
    final location = LaunchLocation.fromJson(
      await _get(Uri.parse('$_base$id/')),
    );
    if (location.id != id) throw const FormatException();
    return location;
  });
}
