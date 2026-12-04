import 'package:cloud_firestore/cloud_firestore.dart';

import 'clothing.dart';

class CatalogueStore {
  const CatalogueStore(this._firestore);

  final FirebaseFirestore _firestore;

  String newClothingId() => _firestore.collection('clothes').doc().id;

  Future<void> createClothing(Clothing clothing) {
    final document = _firestore.collection('clothes').doc(clothing.id);
    final data = {
      'imageUrl': clothing.imageUrl,
      'title': clothing.title,
      'category': clothing.category,
      'size': clothing.size,
      'brand': clothing.brand,
      'price': clothing.price,
    };
    return _firestore.runTransaction<void>((transaction) async {
      final existing = (await transaction.get(document)).data();
      if (existing == null) {
        transaction.set(document, data);
      } else if (!data.entries.every(
        (entry) => existing[entry.key] == entry.value,
      )) {
        throw StateError('Clothing ID already exists');
      }
    }, timeout: const Duration(seconds: 20));
  }

  Stream<List<Clothing>> watchClothes() => _firestore
      .collection('clothes')
      .orderBy('title')
      .snapshots()
      .map(
        (snapshot) => snapshot.docs
            .map((document) => Clothing.fromData(document.id, document.data()))
            .toList(growable: false),
      );
}
