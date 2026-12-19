import 'package:flutter/material.dart';
import '../models/product.dart';

IconData categoryIcon(String category) {
  final c = category.toLowerCase();
  if (c.contains('note') || c.contains('paper')) return Icons.note_alt;
  if (c.contains('pen') || c.contains('stationery')) return Icons.edit;
  if (c.contains('planner')) return Icons.event_note;
  if (c.contains('desk') || c.contains('gear')) return Icons.headphones;
  if (c.contains('snack')) return Icons.fastfood;
  if (c.contains('book')) return Icons.auto_stories;
  if (c.contains('bundle') || c.contains('win')) return Icons.card_giftcard;
  return Icons.shopping_bag;
}

class ProductImage extends StatelessWidget {
  final Product product;
  final double iconSize;
  const ProductImage({super.key, required this.product, this.iconSize = 48});

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      color: Theme.of(context).colorScheme.tertiaryContainer,
      child: Center(
        child: Icon(categoryIcon(product.category), size: iconSize),
      ),
    );

    final url = product.imageUrl;

    if (url.startsWith('http')) {
      return Image.network(
        url,
        fit: BoxFit.cover,
        width: double.infinity,
        errorBuilder: (_, __, ___) => placeholder,
      );
    }

    final path =
        url.isNotEmpty ? url : 'assets/images/products/${product.id}.jpg';
    return Image.asset(
      path,
      fit: BoxFit.cover,
      width: double.infinity,
      errorBuilder: (_, __, ___) => placeholder,
    );
  }
}

class ProductCard extends StatelessWidget {
  final Product product;
  final VoidCallback onTap;
  const ProductCard({super.key, required this.product, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: ProductImage(product: product)),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('${product.price.toStringAsFixed(0)} EGP'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}