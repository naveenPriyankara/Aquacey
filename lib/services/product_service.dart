import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:kkk/models/product.dart';

class ProductService {
  static final CollectionReference _products =
      FirebaseFirestore.instance.collection('products');

  // Get all products (real-time)
  static Stream<List<Product>> getAllProducts() {
    return _products.orderBy('createdAt', descending: true).snapshots().map(
          (snapshot) => snapshot.docs
              .map((doc) => Product.fromMap(doc.data() as Map<String, dynamic>, doc.id))
              .toList(),
        );
  }
}