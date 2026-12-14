import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/config_bloc.dart';
import '../bloc/shop_bloc.dart';
import '../models/product.dart';
import '../theme.dart';
import '../widgets/shared.dart';
import 'detail_screen.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final shop = context.watch<ShopBloc>().state as ShopLoadSuccess;
    final likeEnabled = context.watch<ConfigBloc>().currentConfig.likeEnabled;
    final favorites = shop.products
        .where((product) => shop.isFavorite(product.id))
        .toList();

    return Scaffold(
      appBar: AppBar(title: Text('${shop.currentUser.name} · Favorites')),
      body: favorites.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'No favorite products yet. Tap the heart in the catalog.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: ShopColors.muted),
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(18),
              itemCount: favorites.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final product = favorites[index];
                return _FavoriteTile(
                  product: product,
                  onOpen: () => Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => DetailScreen(product: product),
                    ),
                  ),
                  onRemove: likeEnabled
                      ? () => context.read<ShopBloc>().add(
                          FavoriteToggled(product.id),
                        )
                      : null,
                );
              },
            ),
    );
  }
}

class _FavoriteTile extends StatelessWidget {
  const _FavoriteTile({
    required this.product,
    required this.onOpen,
    this.onRemove,
  });

  final Product product;
  final VoidCallback onOpen;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: ShopColors.card,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              SizedBox(
                width: 82,
                height: 72,
                child: ShoeImage(image: product.image, dark: product.dark),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 5),
                    Text(product.formattedPrice),
                    const SizedBox(height: 4),
                    Text(
                      product.location,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: ShopColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                key: ValueKey('remove-favorite-${product.id}'),
                tooltip: 'Remove from favorites',
                onPressed: onRemove,
                icon: const Icon(Icons.favorite, color: ShopColors.orange),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
