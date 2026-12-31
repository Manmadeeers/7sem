typedef Json = Map<String, dynamic>;

class LaunchLocation {
  LaunchLocation.fromJson(this.json)
    : id = json['id'] as int,
      name = _text(json['name']),
      country = _text(json['country']?['name']),
      active = json['active'] as bool?,
      photo = json['image']?['image_url'] as String?,
      thumbnail = json['image']?['thumbnail_url'] as String?,
      credit = _text(json['image']?['credit']),
      description = _text(json['description']),
      body = _text(json['celestial_body']?['name']),
      timezone = _text(json['timezone_name']),
      latitude = _text(json['latitude']),
      longitude = _text(json['longitude']),
      launches = _text(json['total_launch_count']),
      landings = _text(json['total_landing_count']),
      pads = (json['pads'] as List?)
          ?.map((pad) => _text(pad?['name']))
          .toList();

  final Json json;
  final int id;
  final String name, country, description, body, timezone, latitude, longitude;
  final String launches, landings, credit;
  final bool? active;
  final String? photo, thumbnail;
  final List<String>? pads;

  static String _text(Object? value) {
    final text = value?.toString().trim();
    return text == null || text.isEmpty ? '—' : text;
  }

  String get status => switch (active) {
    true => 'Действует',
    false => 'Не действует',
    null => '—',
  };
}
