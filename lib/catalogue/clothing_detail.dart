import 'package:material_ui/material_ui.dart';

import 'clothing.dart';
import 'clothing_image.dart';

class ClothingDetail extends StatefulWidget {
  const ClothingDetail({
    super.key,
    required this.item,
    required this.onBack,
    required this.addToCart,
  });

  final Clothing item;
  final VoidCallback onBack;
  final Future<void> Function(String clothingId) addToCart;

  @override
  State<ClothingDetail> createState() => _ClothingDetailState();
}

class _ClothingDetailState extends State<ClothingDetail> {
  bool _isAdding = false;

  Future<void> _add() async {
    if (_isAdding) return;
    setState(() => _isAdding = true);

    String message;
    try {
      await widget.addToCart(widget.item.id);
      message = 'Article ajouté au panier.';
    } catch (_) {
      message = 'Impossible d’ajouter cet article. Réessayez.';
    }

    if (!mounted) return;
    setState(() => _isAdding = false);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 940),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final photo = ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: AspectRatio(
                  aspectRatio: 4 / 5,
                  child: ClothingImage(item: item),
                ),
              );
              final details = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextButton.icon(
                    onPressed: widget.onBack,
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Retour'),
                  ),
                  const SizedBox(height: 16),
                  Text(item.title, style: theme.textTheme.headlineMedium),
                  const SizedBox(height: 12),
                  Text(item.priceLabel, style: theme.textTheme.titleLarge),
                  const SizedBox(height: 20),
                  Text('Catégorie : ${item.category}'),
                  const SizedBox(height: 8),
                  Text('Taille : ${item.size}'),
                  const SizedBox(height: 8),
                  Text('Marque : ${item.brand}'),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: _isAdding ? null : _add,
                    icon: _isAdding
                        ? const SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.add_shopping_cart_outlined),
                    label: const Text('Ajouter au panier'),
                  ),
                ],
              );

              if (constraints.maxWidth < 600) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [photo, const SizedBox(height: 24), details],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: photo),
                  const SizedBox(width: 32),
                  Expanded(child: details),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
