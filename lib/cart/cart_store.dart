import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'cart_entry.dart';

class CartStore {
  const CartStore(this._firestore, this._auth);

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> get _entries {
    final user = _auth.currentUser;
    if (user == null) throw StateError('No authenticated cart owner');

    return _firestore.collection('users').doc(user.uid).collection('cartItems');
  }

  Stream<List<CartEntry>> watchEntries() => _entries.snapshots().map(
    (snapshot) => snapshot.docs
        .map(
          (document) => CartEntry(
            id: document.id,
            clothingId: document.data()['clothingId'] as String,
          ),
        )
        .toList(growable: false),
  );

  Future<void> add(String clothingId) async {
    await _entries.add({'clothingId': clothingId});
  }

  Future<void> remove(String cartItemId) => _entries.doc(cartItemId).delete();
}
