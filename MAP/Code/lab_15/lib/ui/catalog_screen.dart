import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/location.dart';
import '../state/locations_state.dart';
import 'detail_screen.dart';
import 'shared.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogState>();
    return Scaffold(
      appBar: AppBar(
        leading: Icon(
          Icons.rocket_launch_rounded,
          color: Theme.of(context).colorScheme.primary,
        ),
        titleSpacing: 0,
        title: Text(
          tab == 0 ? 'Места запуска' : 'Избранное',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          if (tab == 0)
            IconButton(
              tooltip: 'Обновить',
              onPressed: catalog.status == LoadStatus.loading
                  ? null
                  : catalog.load,
              icon: const Icon(Icons.refresh),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: IndexedStack(
              index: tab,
              children: [
                RequestView(
                  catalog,
                  (items) => LocationList(items),
                  updated: catalog.status == LoadStatus.cached
                      ? catalog.updated
                      : null,
                ),
                LocationList(catalog.favorites),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (index) => setState(() => tab = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.public), label: 'Все места'),
          NavigationDestination(
            icon: Icon(Icons.star_outline_rounded),
            selectedIcon: Icon(Icons.star_rounded),
            label: 'Избранное',
          ),
        ],
      ),
    );
  }
}

class LocationList extends StatefulWidget {
  const LocationList(this.items, {super.key});
  final List<LaunchLocation> items;

  @override
  State<LocationList> createState() => _LocationListState();
}

class _LocationListState extends State<LocationList> {
  final search = TextEditingController();
  final scroll = ScrollController();

  @override
  void dispose() {
    search.dispose();
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) {
      return const Center(child: Text('В избранном пока нет мест запуска'));
    }
    final query = search.text.toLowerCase().trim();
    final items = widget.items
        .where(
          (item) =>
              item.name.toLowerCase().contains(query) ||
              item.country.toLowerCase().contains(query),
        )
        .toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: TextField(
            controller: search,
            onChanged: (_) {
              if (scroll.hasClients) scroll.jumpTo(0);
              setState(() {});
            },
            decoration: InputDecoration(
              hintText: 'Название или страна',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Очистить',
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(search.clear),
                    ),
              filled: true,
              fillColor: panel,
              border: OutlineInputBorder(
                borderSide: BorderSide.none,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
        if (items.isEmpty)
          const Expanded(child: Center(child: Text('Ничего не найдено')))
        else
          Expanded(
            child: ListView.separated(
              controller: scroll,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, index) => LocationCard(items[index]),
            ),
          ),
      ],
    );
  }
}

class LocationCard extends StatelessWidget {
  const LocationCard(this.item, {super.key});
  final LaunchLocation item;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: panel,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          FocusScope.of(context).unfocus();
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ChangeNotifierProvider(
                create: (context) =>
                    context.read<CatalogState>().details(item)..load(),
                child: DetailScreen(item),
              ),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: SizedBox.square(
                  dimension: 88,
                  child: LocationPhoto(item.thumbnail ?? item.photo),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(item.country, style: const TextStyle(color: muted)),
                  ],
                ),
              ),
              FavoriteButton(item),
            ],
          ),
        ),
      ),
    );
  }
}
