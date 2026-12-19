import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return Scaffold(
      appBar: AppBar(title: const Text('My Orders')),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('orders')
            .where('userId', isEqualTo: uid)
            .snapshots(),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final docs = snap.data!.docs;
          if (docs.isEmpty) return const Center(child: Text('No orders yet'));
          return ListView(
            children: docs.map((d) {
              final items = List.from(d['items']);
              final data = d.data() as Map<String, dynamic>;
              final payment = data['payment'] as Map<String, dynamic>?;
              final payLine = payment == null
                  ? ''
                  : '\n${payment['label']} • ${payment['status']}';
              return Card(
                child: ListTile(
                  title: Text('${d['total']} EGP  •  ${d['status']}'),
                  isThreeLine: payment != null,
                  subtitle: Text(
                      items.map((i) => '${i['name']} x${i['quantity']}').join(', ') +
                          payLine),
                ),
              );
            }).toList(),
          );
        },
      ),
    );
  }
}