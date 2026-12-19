import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import '../models/product.dart';
import '../widgets/product_card.dart';

class ProductDetailsScreen extends StatelessWidget {
  final Product product;
  const ProductDetailsScreen({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final userRef = FirebaseFirestore.instance.collection('users').doc(uid);

    return Scaffold(
      appBar: AppBar(
        title: Text(product.name),
        actions: [
          StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: userRef.snapshots(),
            builder: (context, snap) {
              final favs =
                  List<String>.from(snap.data?.data()?['favorites'] ?? []);
              final isFav = favs.contains(product.id);
              return IconButton(
                icon: Icon(
                  isFav ? Icons.favorite : Icons.favorite_border,
                  color: isFav ? Colors.red : null,
                ),
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  try {
                    await userRef.set({
                      'favorites': isFav
                          ? FieldValue.arrayRemove([product.id])
                          : FieldValue.arrayUnion([product.id]),
                    }, SetOptions(merge: true));
                  } catch (e) {
                    messenger.showSnackBar(SnackBar(content: Text('$e')));
                  }
                },
              );
            },
          ),
        ],
      ),
      body: ListView(
        children: [
          SizedBox(
            height: 260,
            child: ProductImage(product: product, iconSize: 96),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(product.name,
                    style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 4),
                Text(product.category,
                    style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 12),
                Text('${product.price.toStringAsFixed(0)} EGP',
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                Text(product.description),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children:
                      product.tags.map((t) => Chip(label: Text(t))).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            icon: const Icon(Icons.add_shopping_cart),
            label: const Text('Add to cart'),
            onPressed: () async {
              await userRef.collection('cart').doc(product.id).set(
                {'quantity': FieldValue.increment(1)},
                SetOptions(merge: true),
              );
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Added to cart')),
                );
              }
            },
          ),
        ),
      ),
    );
  }
}