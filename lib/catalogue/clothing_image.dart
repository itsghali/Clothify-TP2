import 'package:material_ui/material_ui.dart';

import 'clothing.dart';

class ClothingImage extends StatelessWidget {
  const ClothingImage({super.key, required this.item});

  final Clothing item;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ColoredBox(
      color: colors.surfaceContainerHighest,
      child: SizedBox.expand(
        child: Image.network(
          item.imageUrl,
          fit: BoxFit.cover,
          semanticLabel: item.title,
          errorBuilder: (context, error, stackTrace) =>
              const Center(child: Icon(Icons.image_not_supported_outlined)),
        ),
      ),
    );
  }
}
