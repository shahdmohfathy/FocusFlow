import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/payment_method.dart';

class OrderService {
  final _db = FirebaseFirestore.instance;

  Future<void> placeOrder({
    int discount = 0,
    PaymentInfo payment = PaymentInfo.cash,
  }) async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final userRef = _db.collection('users').doc(uid);
    final cartRef = userRef.collection('cart');
    final cartSnap = await cartRef.get();
    if (cartSnap.docs.isEmpty) throw Exception('Cart is empty');

    final items = <Map<String, dynamic>>[];
    num total = 0;
    for (final c in cartSnap.docs) {
      final p = await _db.collection('products').doc(c.id).get();
      final qty = ((c.data()['quantity'] ?? 1) as num).toInt();
      final price = p['price'] as num;
      total += price * qty;
      items.add({
        'productId': c.id,
        'name': p['name'],
        'price': price,
        'quantity': qty,
      });
    }

    if (discount > 0) {
      final userSnap = await userRef.get();
      final points = ((userSnap.data()?['points'] ?? 0) as num).toInt();
      if (discount > points) throw Exception('Not enough points');
      if (discount > total * 0.5) throw Exception('Discount too high');
    }

    // Demo payment step. Swap this for a real gateway call (Paymob, Stripe...)
    // and only continue when it reports success.
    if (payment.isOnline) {
      await Future.delayed(const Duration(seconds: 1));
    }

    final batch = _db.batch();
    batch.set(_db.collection('orders').doc(), {
      'userId': uid,
      'items': items,
      'total': total - discount,
      'discount': discount,
      'status': 'Placed',
      'payment': payment.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    if (discount > 0) {
      batch.set(
        userRef,
        {'points': FieldValue.increment(-discount)},
        SetOptions(merge: true),
      );
    }
    for (final c in cartSnap.docs) {
      batch.delete(c.reference);
    }
    await batch.commit();
  }
}