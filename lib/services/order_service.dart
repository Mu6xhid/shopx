import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/order_model.dart';

class OrderService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get _userId {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please login to access your orders.');
    }

    return user.uid;
  }

  // Place a new order in the shared orders collection.
  Future<String> placeOrder(OrderModel order) async {
    final orderDocument = _firestore.collection('orders').doc();

    final orderData = {...order.toMap(), 'userId': _userId};

    await orderDocument.set(orderData);

    return orderDocument.id;
  }

  // Get orders belonging to the logged-in customer.
  Future<List<Map<String, dynamic>>> getOrders() async {
    final snapshot = await _firestore
        .collection('orders')
        .where('userId', isEqualTo: _userId)
        .orderBy('createdAt', descending: true)
        .get();

    return snapshot.docs.map((doc) {
      return {'id': doc.id, ...doc.data()};
    }).toList();
  }

  // Get all orders. Admin permission is enforced by Firestore rules.
  Future<List<Map<String, dynamic>>> getAllOrders() async {
    final snapshot = await _firestore
        .collection('orders')
        .orderBy('createdAt', descending: true)
        .get();

    return snapshot.docs.map((doc) {
      return {'id': doc.id, ...doc.data()};
    }).toList();
  }

  // Update an order's status.
  Future<void> updateOrderStatus(String orderId, String newStatus) async {
    const allowedStatuses = [
      'Placed',
      'Processing',
      'Shipped',
      'Delivered',
      'Cancelled',
    ];

    if (!allowedStatuses.contains(newStatus)) {
      throw Exception('Invalid order status.');
    }

    await _firestore.collection('orders').doc(orderId).update({
      'orderStatus': newStatus,
    });
  }
}
