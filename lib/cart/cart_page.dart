import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../catalogue/clothing.dart';
import '../catalogue/clothing_image.dart';
import '../catalogue/clothing_provider.dart';
import 'cart_provider.dart';

class CartPage extends StatelessWidget {
  const CartPage({super.key});

  Future<void> _remove(
    BuildContext context,
    CartProvider cart,
    String cartItemId,
  ) async {
    try {
      await cart.remove(cartItemId);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible de retirer cet article.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final catalogue = context.watch<ClothingProvider>();
    final hasEntries = cart.entries.isNotEmpty;
    if (cart.hasError || (hasEntries && catalogue.hasError)) {
      return const Center(
        child: Text('Impossible de charger le panier. Rechargez la page.'),
      );
    }
    if (cart.isLoading || (hasEntries && catalogue.isLoading)) {
      return const Center(
        child: CircularProgressIndicator(
          semanticsLabel: 'Chargement du panier',
        ),
      );
    }

    final catalogueById = {for (final item in catalogue.items) item.id: item};
    var total = 0;
    var hasUnavailable = false;
    for (final entry in cart.entries) {
      final price = catalogueById[entry.clothingId]?.price;
      if (price == null) {
        hasUnavailable = true;
      } else {
        total += price;
      }
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: hasEntries
                  ? ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: cart.entries.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, index) {
                        final entry = cart.entries[index];
                        return _CartRow(
                          key: ValueKey(entry.id),
                          item: catalogueById[entry.clothingId],
                          onRemove: cart.isRemoving(entry.id)
                              ? null
                              : () => _remove(context, cart, entry.id),
                        );
                      },
                    )
                  : const Center(child: Text('Votre panier est vide.')),
            ),
            Semantics(
              liveRegion: true,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  hasUnavailable
                      ? 'Total des articles disponibles : $total DH'
                      : 'Total : $total DH',
                  textAlign: TextAlign.end,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CartRow extends StatelessWidget {
  const _CartRow({super.key, required this.item, required this.onRemove});

  final Clothing? item;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final garment = item;
    final title = garment?.title ?? 'Vêtement indisponible';
    final textTheme = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            SizedBox(
              width: 64,
              height: 80,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: garment == null
                    ? const Icon(Icons.image_not_supported_outlined)
                    : ClothingImage(item: garment),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: textTheme.titleMedium),
                  if (garment != null) ...[
                    Text('Taille ${garment.size}'),
                    Text(garment.priceLabel),
                  ],
                ],
              ),
            ),
            IconButton(
              tooltip: 'Retirer $title',
              onPressed: onRemove,
              icon: const Icon(Icons.close),
            ),
          ],
        ),
      ),
    );
  }
}
