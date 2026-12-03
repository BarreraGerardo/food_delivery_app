import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<void> createOrder({
    required String userId,
    required List<Map<String, Object>> items,
    required double total,
    required String address,
    required String paymentMethod, // 'Efectivo' o 'Tarjeta'
  }) async {
    await _db.collection('orders').add({
      'userId': userId,
      'items': items,
      'total': total,
      'address': address,
      'paymentMethod': paymentMethod,
      'status': 'Pendiente',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<QuerySnapshot> getUserOrders(String userId) {
    return _db
        .collection('orders')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }
}