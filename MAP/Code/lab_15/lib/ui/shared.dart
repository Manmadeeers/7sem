import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/location.dart';
import '../state/locations_state.dart';

const panel = Color(0xff15243a);
const muted = Color(0xffadbed2);

class LocationPhoto extends StatelessWidget {
  const LocationPhoto(this.url, {super.key});
  final String? url;

  @override
  Widget build(BuildContext context) {
    const fallback = ColoredBox(
      color: Color(0xff203550),
      child: Center(
        child: Icon(Icons.rocket_launch_outlined, color: muted, size: 32),
      ),
    );
    if (url == null || url!.isEmpty) return fallback;
    return CachedNetworkImage(
      imageUrl: url!,
      fit: BoxFit.cover,
      placeholder: (_, _) =>
          const Center(child: CircularProgressIndicator(strokeWidth: 2)),
      errorWidget: (_, _, _) => fallback,
    );
  }
}

class FavoriteButton extends StatelessWidget {
  const FavoriteButton(this.item, {super.key});
  final LaunchLocation item;

  @override
  Widget build(BuildContext context) {
    final selected = context.select<CatalogState, bool>(
      (state) => state.isFavorite(item.id),
    );
    return IconButton(
      tooltip: selected ? 'Убрать из избранного' : 'Добавить в избранное',
      icon: Icon(
        selected ? Icons.star_rounded : Icons.star_outline_rounded,
        size: 29,
        color: selected ? const Color(0xffffce72) : muted,
      ),
      onPressed: () async {
        final saved = await context.read<CatalogState>().toggle(item);
        if (!saved && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Не удалось изменить избранное.')),
          );
        }
      },
    );
  }
}

class RequestView<T> extends StatelessWidget {
  const RequestView(this.state, this.builder, {super.key, this.updated});
  final LoadState<T> state;
  final Widget Function(T data) builder;
  final DateTime? updated;

  @override
  Widget build(BuildContext context) {
    switch (state.status) {
      case LoadStatus.initial:
      case LoadStatus.loading:
        return const Center(child: CircularProgressIndicator());
      case LoadStatus.error:
        return Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Icon(Icons.cloud_off_outlined, size: 48, color: muted),
                const SizedBox(height: 16),
                Text(
                  state.message,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: state.load,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Повторить'),
                ),
                if (!state.cacheChecked)
                  TextButton(
                    onPressed: state.showCache,
                    child: const Text('Открыть сохранённые данные'),
                  ),
              ],
            ),
          ),
        );
      case LoadStatus.success:
        return builder(state.data as T);
      case LoadStatus.cached:
        final date = updated?.toLocal();
        return Column(
          children: [
            Container(
              width: double.infinity,
              color: const Color(0xff493820),
              padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Сервис недоступен. Показаны сохранённые данные',
                        ),
                        if (date != null)
                          Text(
                            'Обновлено: ${MaterialLocalizations.of(context).formatShortDate(date)}, ${TimeOfDay.fromDateTime(date).format(context)}',
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: state.load,
                    tooltip: 'Повторить',
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
            ),
            Expanded(child: builder(state.data as T)),
          ],
        );
    }
  }
}
