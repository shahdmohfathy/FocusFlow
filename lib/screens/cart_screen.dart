import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import '../models/product.dart';
import '../widgets/product_card.dart';
import '../services/order_service.dart';
import '../models/payment_method.dart';
import '../widgets/payment_picker.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  bool _usePoints = false;
  bool _busy = false;
  PaymentInfo _payment = PaymentInfo.cash;

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final userRef = FirebaseFirestore.instance.collection('users').doc(uid);
    final cartRef = userRef.collection('cart');

    return Scaffold(
      appBar: AppBar(title: const Text('My Cart')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('products').snapshots(),
        builder: (context, productSnap) {
          if (!productSnap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final products = {
            for (final d in productSnap.data!.docs)
              d.id: Product.fromMap(d.id, d.data())
          };

          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: cartRef.snapshots(),
            builder: (context, cartSnap) {
              if (!cartSnap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final items = cartSnap.data!.docs
                  .where((d) => products.containsKey(d.id))
                  .toList();

              if (items.isEmpty) {
                return const Center(child: Text('Your cart is empty'));
              }

              double total = 0;
              for (final d in items) {
                final qty = ((d.data()['quantity'] ?? 1) as num).toInt();
                total += products[d.id]!.price * qty;
              }

              return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: userRef.snapshots(),
                builder: (context, userSnap) {
                  final points =
                      ((userSnap.data?.data()?['points'] ?? 0) as num).toInt();
                  final maxDiscount = (total * 0.5).floor();
                  final canUse = points < maxDiscount ? points : maxDiscount;
                  final discount = _usePoints ? canUse : 0;
                  final finalTotal = total - discount;

                  return Column(
                    children: [
                      Expanded(
                        child: ListView.builder(
                          itemCount: items.length,
                          itemBuilder: (_, i) {
                            final doc = items[i];
                            final product = products[doc.id]!;
                            final qty =
                                ((doc.data()['quantity'] ?? 1) as num).toInt();

                            return ListTile(
                              leading: SizedBox(
                                width: 56,
                                height: 56,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: ProductImage(
                                      product: product, iconSize: 28),
                                ),
                              ),
                              title: Text(product.name),
                              subtitle: Text(
                                  '${(product.price * qty).toStringAsFixed(0)} EGP'),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(
                                        Icons.remove_circle_outline),
                                    onPressed: () {
                                      if (qty <= 1) {
                                        doc.reference.delete();
                                      } else {
                                        doc.reference.update({
                                          'quantity': FieldValue.increment(-1)
                                        });
                                      }
                                    },
                                  ),
                                  Text('$qty',
                                      style: const TextStyle(fontSize: 16)),
                                  IconButton(
                                    icon:
                                        const Icon(Icons.add_circle_outline),
                                    onPressed: () => doc.reference.update(
                                        {'quantity': FieldValue.increment(1)}),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () => doc.reference.delete(),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                      SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text('Use my points ($points pts)'),
                                subtitle: Text(
                                    '1 point = 1 EGP, up to $maxDiscount EGP off'),
                                value: _usePoints,
                                onChanged: points > 0
                                    ? (v) => setState(() => _usePoints = v)
                                    : null,
                              ),
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: Icon(paymentIcon(_payment.type)),
                                title: const Text('Payment method'),
                                subtitle: Text(_payment.title),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: _busy
                                    ? null
                                    : () async {
                                        final picked = await showPaymentPicker(
                                            context, _payment);
                                        if (picked != null && mounted) {
                                          setState(() => _payment = picked);
                                        }
                                      },
                              ),
                              if (discount > 0)
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text('Points discount'),
                                    Text('-$discount EGP',
                                        style: const TextStyle(
                                            color: Colors.green)),
                                  ],
                                ),
                              const SizedBox(height: 4),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Total',
                                      style: TextStyle(fontSize: 18)),
                                  Text('${finalTotal.toStringAsFixed(0)} EGP',
                                      style: const TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold)),
                                ],
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: FilledButton(
                                  onPressed: _busy
                                      ? null
                                      : () async {
                                          final messenger =
                                              ScaffoldMessenger.of(context);
                                          final navigator =
                                              Navigator.of(context);
                                          setState(() => _busy = true);
                                          try {
                                            await OrderService().placeOrder(
                                                discount: discount,
                                                payment: _payment);
                                            messenger.showSnackBar(
                                              const SnackBar(
                                                  content: Text(
                                                      'Order placed! 🎉')),
                                            );
                                            navigator.pop();
                                          } catch (e) {
                                            messenger.showSnackBar(
                                              SnackBar(content: Text('$e')),
                                            );
                                            if (mounted) {
                                              setState(() => _busy = false);
                                            }
                                          }
                                        },
                                  child: Text(_busy
                                      ? 'Processing...'
                                      : _payment.isOnline
                                          ? 'Pay ${finalTotal.toStringAsFixed(0)} EGP'
                                          : 'Place order (pay on delivery)'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}