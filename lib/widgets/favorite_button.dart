import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FavoriteButton extends StatelessWidget {
  final String productId;
  const FavoriteButton({super.key, required this.productId});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final userRef = FirebaseFirestore.instance.collection('users').doc(uid);

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: userRef.snapshots(),
      builder: (context, snap) {
        final favs = List<String>.from(snap.data?.data()?['favorites'] ?? []);
        final isFav = favs.contains(productId);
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
                    ? FieldValue.arrayRemove([productId])
                    : FieldValue.arrayUnion([productId]),
              }, SetOptions(merge: true));
            } catch (e) {
              messenger.showSnackBar(SnackBar(content: Text('$e')));
            }
          },
        );
      },
    );
  }
}