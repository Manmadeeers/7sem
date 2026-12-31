import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/location.dart';
import '../state/locations_state.dart';
import 'shared.dart';

class DetailScreen extends StatelessWidget {
  const DetailScreen(this.item, {super.key});
  final LaunchLocation item;

  @override
  Widget build(BuildContext context) {
    final detail = context.watch<LoadState<LaunchLocation>>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Место запуска'),
        actions: [FavoriteButton(detail.data ?? item)],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: RequestView(detail, (data) => _Details(data)),
          ),
        ),
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details(this.item);
  final LaunchLocation item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final facts = {
      'Страна': item.country,
      'Статус': item.status,
      'Небесное тело': item.body,
      'Широта': item.latitude,
      'Долгота': item.longitude,
      'Часовой пояс': item.timezone,
    };
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 30),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: AspectRatio(
            aspectRatio: 1.7,
            child: LocationPhoto(item.photo ?? item.thumbnail),
          ),
        ),
        if (item.credit != '—')
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'Фото: ${item.credit}',
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
          ),
        const SizedBox(height: 18),
        Text(
          item.name,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: _Metric('Запуски', item.launches)),
            const SizedBox(width: 12),
            Expanded(child: _Metric('Посадки', item.landings)),
          ],
        ),
        const SizedBox(height: 16),
        for (final entry in facts.entries)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(entry.key, style: const TextStyle(color: muted)),
                ),
                Expanded(child: Text(entry.value, textAlign: TextAlign.end)),
              ],
            ),
          ),
        const SizedBox(height: 18),
        Text('Описание', style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(item.description, style: const TextStyle(height: 1.5)),
        const SizedBox(height: 20),
        Text('Стартовые площадки', style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        if (item.pads == null || item.pads!.isEmpty)
          const Text('—')
        else
          for (final pad in item.pads!)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Icon(
                    Icons.launch,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(pad)),
                ],
              ),
            ),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value);
  final String label, value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          Text(label, style: const TextStyle(color: muted)),
        ],
      ),
    );
  }
}
