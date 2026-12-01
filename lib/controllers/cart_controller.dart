import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/cart_item_model.dart';
import '../models/product_model.dart';

class CartController extends ChangeNotifier {
  CartController._();

  static final CartController instance = CartController._();

  static const String _cartKey = 'shopx_cart_items';

  final List<CartItemModel> _items = [];

  bool _isInitialized = false;

  List<CartItemModel> get items => List.unmodifiable(_items);

  int get totalItems {
    return _items.fold(0, (sum, item) => sum + item.quantity);
  }

  double get totalPrice {
    return _items.fold(0, (sum, item) => sum + item.totalPrice);
  }

  // Load saved cart items from device storage.
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final savedCart = prefs.getString(_cartKey);

      if (savedCart != null) {
        final List<dynamic> decodedCart = jsonDecode(savedCart);

        _items.clear();

        for (final item in decodedCart) {
          final product = ProductModel.fromJson(
            Map<String, dynamic>.from(item['product']),
          );

          final quantity = item['quantity'] as int;

          _items.add(CartItemModel(product: product, quantity: quantity));
        }
      }

      _isInitialized = true;
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading cart: $e');
      _isInitialized = true;
    }
  }

  // Save current cart items to device storage.
  Future<void> _saveCart() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final cartData = _items.map((item) {
        return {'product': item.product.toJson(), 'quantity': item.quantity};
      }).toList();

      await prefs.setString(_cartKey, jsonEncode(cartData));
    } catch (e) {
      debugPrint('Error saving cart: $e');
    }
  }

  void addToCart(ProductModel product) {
    final index = _items.indexWhere((item) => item.product.id == product.id);

    if (index != -1) {
      _items[index].quantity++;
    } else {
      _items.add(CartItemModel(product: product));
    }

    _saveCart();
    notifyListeners();
  }

  void increaseQuantity(int productId) {
    final index = _items.indexWhere((item) => item.product.id == productId);

    if (index != -1) {
      _items[index].quantity++;

      _saveCart();
      notifyListeners();
    }
  }

  void decreaseQuantity(int productId) {
    final index = _items.indexWhere((item) => item.product.id == productId);

    if (index != -1) {
      if (_items[index].quantity > 1) {
        _items[index].quantity--;
      } else {
        _items.removeAt(index);
      }

      _saveCart();
      notifyListeners();
    }
  }

  void removeFromCart(int productId) {
    _items.removeWhere((item) => item.product.id == productId);

    _saveCart();
    notifyListeners();
  }

  void clearCart() {
    _items.clear();

    _saveCart();
    notifyListeners();
  }
}
