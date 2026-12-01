import 'package:cloud_firestore/cloud_firestore.dart';

import 'address_model.dart';
import 'cart_item_model.dart';

class OrderModel {
  final String id;
  final List<CartItemModel> items;
  final AddressModel deliveryAddress;
  final double subtotal;
  final double shippingFee;
  final double total;
  final String paymentMethod;
  final String paymentStatus;
  final String orderStatus;
  final DateTime createdAt;

  OrderModel({
    this.id = '',
    required this.items,
    required this.deliveryAddress,
    required this.subtotal,
    required this.shippingFee,
    required this.total,
    required this.paymentMethod,
    this.paymentStatus = 'Pending',
    this.orderStatus = 'Placed',
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'items': items.map((item) {
        return {
          'productId': item.product.id,
          'title': item.product.title,
          'image': item.product.image,
          'price': item.product.price,
          'quantity': item.quantity,
          'totalPrice': item.totalPrice,
        };
      }).toList(),
      'deliveryAddress': deliveryAddress.toMap(),
      'subtotal': subtotal,
      'shippingFee': shippingFee,
      'total': total,
      'paymentMethod': paymentMethod,
      'paymentStatus': paymentStatus,
      'orderStatus': orderStatus,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
