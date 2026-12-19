import 'package:cloud_firestore/cloud_firestore.dart';
import 'cart_item.dart';

class OrderModel {
  final String id, userId, status;
  final List<CartItem> items;
  final double total, discount;
  final DateTime createdAt;
  final Map<String, dynamic> payment;

  OrderModel({
    required this.id,
    required this.userId,
    required this.items,
    required this.total,
    this.discount = 0,
    this.status = 'placed',
    required this.createdAt,
    this.payment = const {},
  });

  factory OrderModel.fromMap(String id, Map<String, dynamic> m) => OrderModel(
        id: id,
        userId: m['userId'] ?? '',
        items: (m['items'] as List? ?? [])
            .map((e) => CartItem.fromMap(Map<String, dynamic>.from(e)))
            .toList(),
        total: (m['total'] ?? 0).toDouble(),
        discount: (m['discount'] ?? 0).toDouble(),
        status: m['status'] ?? 'placed',
        createdAt: (m['createdAt'] as Timestamp).toDate(),
        payment: Map<String, dynamic>.from(m['payment'] ?? {}),
      );

  Map<String, dynamic> toMap() => {
        'userId': userId,
        'items': items.map((e) => e.toMap()).toList(),
        'total': total,
        'discount': discount,
        'status': status,
        'createdAt': Timestamp.fromDate(createdAt),
        'payment': payment,
      };
}