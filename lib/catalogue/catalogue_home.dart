import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../cart/cart_entry.dart';
import '../cart/cart_page.dart';
import '../cart/cart_provider.dart';
import 'clothing.dart';
import 'clothing_detail.dart';
import 'clothing_image.dart';
import 'clothing_provider.dart';

class CatalogueHome extends StatefulWidget {
  const CatalogueHome({
    super.key,
    required this.watchClothes,
    required this.addToCart,
    required this.watchCart,
    required this.removeFromCart,
    required this.profilePage,
  });

  final Stream<List<Clothing>> Function() watchClothes;
  final Future<void> Function(String clothingId) addToCart;
  final Stream<List<CartEntry>> Function() watchCart;
  final Future<void> Function(String cartItemId) removeFromCart;
  final Widget profilePage;

  @override
  State<CatalogueHome> createState() => _CatalogueHomeState();
}

class _CatalogueHomeState extends State<CatalogueHome> {
  static const _tabs = ['Acheter', 'Panier', 'Profil'];
  int _tab = 0;
  Clothing? _selected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return ChangeNotifierProvider(
      create: (_) => ClothingProvider(widget.watchClothes),
      child: Scaffold(
        appBar: AppBar(
          title: Text(_tab == 0 && _selected != null ? 'Détail' : _tabs[_tab]),
        ),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _tab,
          selectedItemColor: colors.primary,
          unselectedItemColor: colors.onSurfaceVariant,
          onTap: (index) => setState(() {
            _tab = index;
            _selected = null;
          }),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.storefront_outlined),
              label: 'Acheter',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.shopping_bag_outlined),
              label: 'Panier',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              label: 'Profil',
            ),
          ],
        ),
        body: SafeArea(child: _body()),
      ),
    );
  }

  Widget _body() {
    if (_tab == 1) {
      return ChangeNotifierProvider(
        create: (_) => CartProvider(widget.watchCart(), widget.removeFromCart),
        child: const CartPage(),
      );
    }
    if (_tab == 2) {
      return widget.profilePage;
    }

    final selected = _selected;
    if (selected == null) {
      return _CatalogueGrid(
        onSelect: (item) => setState(() => _selected = item),
      );
    }

    return Consumer<ClothingProvider>(
      builder: (context, catalogue, child) {
        final item =
            catalogue.items
                .where((entry) => entry.id == selected.id)
                .firstOrNull ??
            selected;
        return ClothingDetail(
          item: item,
          onBack: () => setState(() => _selected = null),
          addToCart: widget.addToCart,
        );
      },
    );
  }
}

class _CatalogueGrid extends StatelessWidget {
  const _CatalogueGrid({required this.onSelect});

  final ValueChanged<Clothing> onSelect;

  @override
  Widget build(BuildContext context) {
    final catalogue = context.watch<ClothingProvider>();
    if (catalogue.isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          semanticsLabel: 'Chargement du catalogue',
        ),
      );
    }
    if (catalogue.hasError) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Impossible de charger le catalogue.'),
            TextButton(
              onPressed: catalogue.reload,
              child: const Text('Réessayer'),
            ),
          ],
        ),
      );
    }
    if (catalogue.items.isEmpty) {
      return const Center(child: Text('Aucun vêtement disponible.'));
    }

    return LayoutBuilder(
      builder: (context, box) {
        final width = math.min(box.maxWidth, 1440.0);
        final columns = width < 600
            ? 2
            : width < 1024
            ? 3
            : 4;
        const gap = 16.0;
        final cardWidth = (width - gap * (columns + 1)) / columns;
        final textHeight = MediaQuery.textScalerOf(context).scale(14) * 6;

        return Center(
          child: SizedBox(
            width: width,
            child: GridView.builder(
              key: const PageStorageKey('clothes-grid'),
              itemCount: catalogue.items.length,
              padding: const EdgeInsets.all(gap),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: gap,
                mainAxisSpacing: gap,
                mainAxisExtent:
                    cardWidth * 1.25 + textHeight + _CatalogueCard.padding * 2,
              ),
              itemBuilder: (context, index) {
                final item = catalogue.items[index];
                return _CatalogueCard(item: item, onTap: () => onSelect(item));
              },
            ),
          ),
        );
      },
    );
  }
}

class _CatalogueCard extends StatelessWidget {
  const _CatalogueCard({required this.item, required this.onTap});

  static const padding = 12.0;

  final Clothing item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 4 / 5,
              child: ClothingImage(item: item),
            ),
            Padding(
              padding: const EdgeInsets.all(padding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: theme.textTheme.titleSmall,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    'Taille ${item.size}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    item.priceLabel,
                    style: theme.textTheme.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
