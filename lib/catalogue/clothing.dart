class Clothing {
  const Clothing({
    required this.id,
    required this.imageUrl,
    required this.title,
    required this.category,
    required this.size,
    required this.brand,
    required this.price,
  });

  factory Clothing.fromData(String id, Map<String, dynamic> data) => Clothing(
    id: id,
    imageUrl: data['imageUrl'] as String,
    title: data['title'] as String,
    category: data['category'] as String,
    size: data['size'] as String,
    brand: data['brand'] as String,
    price: data['price'] as int,
  );

  final String id;
  final String imageUrl;
  final String title;
  final String category;
  final String size;
  final String brand;
  final int price;

  String get priceLabel => '$price DH';
}
