import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../../theme/app_theme.dart';
import '../../controllers/cart_controller.dart';
import '../../models/address_model.dart';
import '../../models/cart_item_model.dart';
import '../../models/order_model.dart';
import '../../services/order_service.dart';
import '../../services/backend_service.dart';
import 'address_screen.dart';

class CheckoutScreen extends StatefulWidget {
  final AddressModel selectedAddress;

  const CheckoutScreen({super.key, required this.selectedAddress});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final CartController _cart = CartController.instance;
  final OrderService _orderService = OrderService();
  final BackendService _backendService = BackendService();

  late Razorpay _razorpay;

  static const double _freeShippingThreshold = 50.0;
  static const double _shippingFee = 2.0;

  late AddressModel _selectedAddress;

  bool _isPlacingOrder = false;
  String _paymentMethod = 'COD';

  @override
  void initState() {
    super.initState();

    _selectedAddress = widget.selectedAddress;

    _razorpay = Razorpay();

    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);

    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);

    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
  }

  @override
  void dispose() {
    _razorpay.clear();
    super.dispose();
  }

  double get _subtotal => _cart.totalPrice;

  double get _shippingCost {
    return _subtotal >= _freeShippingThreshold ? 0 : _shippingFee;
  }

  double get _finalTotal => _subtotal + _shippingCost;

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: isError ? Colors.red : AppColors.surfaceLight,
        ),
      );
  }

  Future<void> _changeAddress() async {
    final address = await Navigator.push<AddressModel>(
      context,
      MaterialPageRoute(builder: (_) => const AddressScreen()),
    );

    if (address != null && mounted) {
      setState(() {
        _selectedAddress = address;
      });
    }
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: 13,
        fontWeight: FontWeight.bold,
        letterSpacing: 1.2,
      ),
    );
  }

  Widget _summaryRow(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddressCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                color: AppColors.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'DELIVERING TO',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
              ),
              TextButton(
                onPressed: _isPlacingOrder ? null : _changeAddress,
                child: const Text('CHANGE'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            _selectedAddress.fullName,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _selectedAddress.phone,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            [
              _selectedAddress.addressLine1,
              if (_selectedAddress.addressLine2.isNotEmpty)
                _selectedAddress.addressLine2,
              _selectedAddress.city,
              _selectedAddress.state,
              _selectedAddress.postalCode,
              _selectedAddress.country,
            ].join(', '),
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductItem(CartItemModel item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 65,
            height: 75,
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Image.network(
              item.product.image,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) {
                return const Icon(
                  Icons.image_not_supported,
                  color: AppColors.textSecondary,
                );
              },
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.product.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  'Quantity: ${item.quantity}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '\$${item.totalPrice.toStringAsFixed(2)}',
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentMethod() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          RadioListTile<String>(
            value: 'COD',
            groupValue: _paymentMethod,
            activeColor: AppColors.primary,
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Cash on Delivery',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: const Text(
              'Pay when your order arrives',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
            ),
            onChanged: _isPlacingOrder
                ? null
                : (value) {
                    if (value != null) {
                      setState(() => _paymentMethod = value);
                    }
                  },
          ),
          const Divider(),
          RadioListTile<String>(
            value: 'Razorpay',
            groupValue: _paymentMethod,
            activeColor: AppColors.primary,
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Razorpay',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: const Text(
              'Pay securely online',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
            ),
            secondary: const Icon(Icons.credit_card, color: AppColors.primary),
            onChanged: _isPlacingOrder
                ? null
                : (value) {
                    if (value != null) {
                      setState(() => _paymentMethod = value);
                    }
                  },
          ),
        ],
      ),
    );
  }

  // MAIN CHECKOUT ACTION
  Future<void> _placeOrder() async {
    if (_isPlacingOrder) return;

    if (_cart.items.isEmpty) {
      _showMessage('Your cart is empty.', isError: true);
      return;
    }

    if (_paymentMethod == 'Razorpay') {
      await _startRazorpayPayment();
    } else {
      await _placeCodOrder();
    }
  }

  // CASH ON DELIVERY
  Future<void> _placeCodOrder() async {
    setState(() => _isPlacingOrder = true);

    try {
      final order = OrderModel(
        items: List<CartItemModel>.from(_cart.items),
        deliveryAddress: _selectedAddress,
        subtotal: _subtotal,
        shippingFee: _shippingCost,
        total: _finalTotal,
        paymentMethod: 'COD',
        paymentStatus: 'Pending',
        orderStatus: 'Placed',
        createdAt: DateTime.now(),
      );

      final orderId = await _orderService.placeOrder(order);

      _cart.clearCart();

      if (!mounted) return;

      await _showOrderSuccess(
        orderId: orderId,
        message: 'Your Cash on Delivery order has been placed successfully.',
        paymentLabel: 'PAYMENT: CASH ON DELIVERY',
        total: order.total,
      );
    } catch (e) {
      _showMessage('Unable to place order: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isPlacingOrder = false);
      }
    }
  }

  // CREATE BACKEND ORDER AND OPEN RAZORPAY
  Future<void> _startRazorpayPayment() async {
    setState(() => _isPlacingOrder = true);

    try {
      final orderData = await _backendService.createPaymentOrder(
        items: List<CartItemModel>.from(_cart.items),
        deliveryAddress: _selectedAddress,
      );

      final razorpayOrderId = orderData['razorpayOrderId'];
      final shopxOrderId = orderData['shopxOrderId'];
      final keyId = orderData['keyId'];
      final amount = orderData['amount'];
      final currency = orderData['currency'];

      if (razorpayOrderId == null ||
          shopxOrderId == null ||
          keyId == null ||
          amount == null ||
          currency == null) {
        throw Exception('Incomplete payment order details from backend.');
      }

      final user = FirebaseAuth.instance.currentUser;

      final options = {
        'key': keyId,
        'amount': amount,
        'currency': currency,
        'order_id': razorpayOrderId,
        'name': 'ShopX',
        'description': 'ShopX Order Payment',
        'prefill': {
          'contact': _selectedAddress.phone,
          if (user?.email != null) 'email': user!.email,
        },
        'theme': {'color': '#D6B46A'},
      };

      // Keep the ShopX order ID for payment verification.
      _pendingShopxOrderId = shopxOrderId.toString();

      _razorpay.open(options);
    } catch (e) {
      _pendingShopxOrderId = null;

      if (mounted) {
        setState(() => _isPlacingOrder = false);
        _showMessage('Unable to start payment: $e', isError: true);
      }
    }
  }

  String? _pendingShopxOrderId;

  // RAZORPAY PAYMENT SUCCESS CALLBACK
  void _handlePaymentSuccess(PaymentSuccessResponse response) async {
    final shopxOrderId = _pendingShopxOrderId;

    if (shopxOrderId == null ||
        response.orderId == null ||
        response.paymentId == null ||
        response.signature == null) {
      _showMessage(
        'Payment details are incomplete. Please contact support.',
        isError: true,
      );
      if (mounted) {
        setState(() => _isPlacingOrder = false);
      }
      return;
    }

    try {
      final result = await _backendService.verifyPayment(
        shopxOrderId: shopxOrderId,
        razorpayOrderId: response.orderId!,
        razorpayPaymentId: response.paymentId!,
        razorpaySignature: response.signature!,
      );

      if (result['success'] != true) {
        throw Exception('Backend could not verify the payment.');
      }

      _pendingShopxOrderId = null;

      _cart.clearCart();

      if (!mounted) return;

      await _showOrderSuccess(
        orderId: shopxOrderId,
        message: 'Your online payment was verified successfully.',
        paymentLabel: 'PAYMENT: PAID',
        total: _finalTotal,
      );
    } catch (e) {
      _showMessage(
        'Payment verification failed: $e. Do not retry payment immediately. Check your order status first.',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isPlacingOrder = false);
      }
    }
  }

  // RAZORPAY PAYMENT FAILURE / CANCELLATION
  void _handlePaymentError(PaymentFailureResponse response) {
    _pendingShopxOrderId = null;

    if (!mounted) return;

    setState(() => _isPlacingOrder = false);

    _showMessage(
      response.message ?? 'Payment was cancelled or unsuccessful.',
      isError: true,
    );
  }

  // EXTERNAL WALLET CALLBACK
  void _handleExternalWallet(ExternalWalletResponse response) {
    _showMessage(
      'Selected wallet: ${response.walletName ?? 'External wallet'}',
    );
  }

  // SUCCESS DIALOG
  Future<void> _showOrderSuccess({
    required String orderId,
    required String message,
    required String paymentLabel,
    required double total,
  }) async {
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle, color: Colors.green, size: 65),
              const SizedBox(height: 18),
              const Text(
                'ORDER PLACED!',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Order ID: $orderId',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.primary, fontSize: 11),
              ),
              const SizedBox(height: 8),
              Text(
                paymentLabel,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Total: \$${total.toStringAsFixed(2)}',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  },
                  child: const Text('CONTINUE SHOPPING'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'CHECKOUT',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            letterSpacing: 2,
          ),
        ),
      ),
      body: AnimatedBuilder(
        animation: _cart,
        builder: (context, child) {
          final subtotal = _subtotal;
          final shipping = _shippingCost;
          final total = _finalTotal;

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    _sectionTitle('DELIVERY ADDRESS'),
                    const SizedBox(height: 14),
                    _buildAddressCard(),

                    const SizedBox(height: 28),

                    _sectionTitle('ORDER ITEMS (${_cart.totalItems})'),
                    const SizedBox(height: 14),

                    ..._cart.items.map(_buildProductItem),

                    const SizedBox(height: 18),

                    _sectionTitle('PAYMENT METHOD'),
                    const SizedBox(height: 14),
                    _buildPaymentMethod(),

                    const SizedBox(height: 28),

                    _sectionTitle('PRICE DETAILS'),
                    const SizedBox(height: 12),

                    Container(
                      padding: const EdgeInsets.all(17),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          _summaryRow('Total items', '${_cart.totalItems}'),
                          _summaryRow(
                            'Subtotal',
                            '\$${subtotal.toStringAsFixed(2)}',
                          ),
                          _summaryRow(
                            'Shipping',
                            shipping == 0
                                ? 'FREE'
                                : '\$${shipping.toStringAsFixed(2)}',
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 10),
                            child: Divider(),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'TOTAL',
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                '\$${total.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            subtotal >= _freeShippingThreshold
                                ? 'You qualify for free shipping!'
                                : 'Add \$${(_freeShippingThreshold - subtotal).toStringAsFixed(2)} '
                                      'more to get free shipping.',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 10,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  child: SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                      onPressed: _isPlacingOrder || _cart.items.isEmpty
                          ? null
                          : _placeOrder,
                      style: ElevatedButton.styleFrom(
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                      child: _isPlacingOrder
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              _paymentMethod == 'COD'
                                  ? 'PLACE COD ORDER'
                                  : 'PAY NOW',
                            ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}