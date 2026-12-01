import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';

import '../models/cart_item_model.dart';
import '../models/address_model.dart';

class BackendService {
  // Local backend URL for your physical Android phone.
  static const String baseUrl = 'http://192.168.1.102:5000';

  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<String> _getAuthToken() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please login before making a payment.');
    }

    final token = await user.getIdToken();

    if (token == null || token.isEmpty) {
      throw Exception('Unable to retrieve authentication token.');
    }

    return token;
  }

  Future<Map<String, String>> _getHeaders() async {
    final token = await _getAuthToken();

    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    final decoded = jsonDecode(response.body);

    if (decoded is! Map<String, dynamic>) {
      throw Exception('Invalid response from ShopX backend.');
    }

    return decoded;
  }

  Future<Map<String, dynamic>> createPaymentOrder({
    required List<CartItemModel> items,
    required AddressModel deliveryAddress,
  }) async {
    try {
      if (items.isEmpty) {
        throw Exception('Your cart is empty.');
      }

      final response = await http
          .post(
            Uri.parse('$baseUrl/api/payments/create-order'),
            headers: await _getHeaders(),
            body: jsonEncode({
              'items': items.map((item) {
                return {
                  'productId': item.product.id,
                  'quantity': item.quantity,
                };
              }).toList(),
              'deliveryAddress': deliveryAddress.toMap(),
            }),
          )
          .timeout(const Duration(seconds: 30));

      final responseData = _decodeResponse(response);

      if (response.statusCode == 201 && responseData['success'] == true) {
        return Map<String, dynamic>.from(responseData['data']);
      }

      throw Exception(
        responseData['message'] ?? 'Unable to create payment order.',
      );
    } catch (e) {
      throw Exception('Payment order creation failed: $e');
    }
  }

  Future<Map<String, dynamic>> verifyPayment({
    required String shopxOrderId,
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/api/payments/verify-payment'),
            headers: await _getHeaders(),
            body: jsonEncode({
              'shopxOrderId': shopxOrderId,
              'razorpayOrderId': razorpayOrderId,
              'razorpayPaymentId': razorpayPaymentId,
              'razorpaySignature': razorpaySignature,
            }),
          )
          .timeout(const Duration(seconds: 30));

      final responseData = _decodeResponse(response);

      if (response.statusCode == 200 && responseData['success'] == true) {
        return responseData;
      }

      throw Exception(
        responseData['message'] ?? 'Payment verification failed.',
      );
    } catch (e) {
      throw Exception('Payment verification error: $e');
    }
  }
}
