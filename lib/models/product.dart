class Product {
  final String id, name, description, category, imageUrl;
  final double price;
  final List<String> tags;

  Product({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.imageUrl,
    required this.price,
    this.tags = const [],
  });

  factory Product.fromMap(String id, Map<String, dynamic> m) => Product(
        id: id,
        name: m['name'] ?? '',
        description: m['description'] ?? '',
        category: m['category'] ?? '',
        imageUrl: m['imageUrl'] ?? '',
        price: (m['price'] ?? 0).toDouble(),
        tags: List<String>.from(m['tags'] ?? []),
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'description': description,
        'category': category,
        'imageUrl': imageUrl,
        'price': price,
        'tags': tags,
      };
}