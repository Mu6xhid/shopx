import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

class OrderDetailsScreen extends StatelessWidget {
  final Map<String, dynamic> order;

  const OrderDetailsScreen({super.key, required this.order});

  static const List<String> _trackingStages = [
    'Placed',
    'Processing',
    'Shipped',
    'Delivered',
  ];

  @override
  Widget build(BuildContext context) {
    final items = List<Map<String, dynamic>>.from(order['items'] ?? []);

    final address = Map<String, dynamic>.from(order['deliveryAddress'] ?? {});

    final orderStatus = (order['orderStatus'] ?? 'Placed').toString();
    final paymentStatus = (order['paymentStatus'] ?? 'Pending').toString();

    final subtotal = (order['subtotal'] ?? 0).toDouble();
    final shippingFee = (order['shippingFee'] ?? 0).toDouble();
    final total = (order['total'] ?? 0).toDouble();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Order Details'),
        backgroundColor: AppColors.background,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ORDER TRACKING
            _sectionTitle('Order Tracking'),
            _buildTrackingCard(orderStatus),

            const SizedBox(height: 24),

            // PRODUCTS
            _sectionTitle('Products (${items.length})'),
            _infoCard(
              items.map((item) {
                final title = item['title'] ?? 'Product';
                final image = item['image'] ?? '';
                final price = (item['price'] ?? 0).toDouble();
                final quantity = item['quantity'] ?? 1;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.network(
                          image,
                          width: 65,
                          height: 65,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            width: 65,
                            height: 65,
                            color: AppColors.surfaceLight,
                            child: const Icon(Icons.image_not_supported),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              'Quantity: $quantity',
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '\$${(price * quantity).toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 24),

            // DELIVERY ADDRESS
            _sectionTitle('Delivery Address'),
            _infoCard([
              _infoRow('Name', address['fullName'] ?? ''),
              _infoRow('Phone', address['phone'] ?? ''),
              _infoRow('Address', address['addressLine1'] ?? ''),
              if ((address['addressLine2'] ?? '').toString().isNotEmpty)
                _infoRow('Area', address['addressLine2']),
              _infoRow('City', address['city'] ?? ''),
              _infoRow('State', address['state'] ?? ''),
              _infoRow('Postal Code', address['postalCode'] ?? ''),
              _infoRow('Country', address['country'] ?? ''),
            ]),

            const SizedBox(height: 24),

            // PAYMENT INFORMATION
            _sectionTitle('Payment Information'),
            _infoCard([
              _infoRow('Payment Method', order['paymentMethod'] ?? ''),
              _infoRow('Payment Status', paymentStatus),
            ]),

            const SizedBox(height: 24),

            // PRICE SUMMARY
            _sectionTitle('Price Summary'),
            _infoCard([
              _infoRow('Subtotal', '\$${subtotal.toStringAsFixed(2)}'),
              _infoRow('Shipping Fee', '\$${shippingFee.toStringAsFixed(2)}'),
              const Divider(height: 24),
              _infoRow('Total', '\$${total.toStringAsFixed(2)}', isTotal: true),
            ]),

            const SizedBox(height: 24),

            // ORDER INFORMATION
            _sectionTitle('Order Information'),
            _infoCard([_infoRow('Order ID', order['id'] ?? '')]),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  // TRACKING CARD
  Widget _buildTrackingCard(String status) {
    final normalizedStatus = status.trim().toLowerCase();

    if (normalizedStatus == 'cancelled') {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Row(
          children: [
            Icon(Icons.cancel_outlined, color: AppColors.error, size: 30),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Order Cancelled',
                    style: TextStyle(
                      color: AppColors.error,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'This order has been cancelled.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final currentIndex = _trackingStages.indexWhere(
      (stage) => stage.toLowerCase() == normalizedStatus,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'CURRENT STATUS',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            status,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 22),

          if (currentIndex == -1)
            Text(
              'Tracking stages are unavailable for this status.',
              style: TextStyle(color: AppColors.textSecondary),
            )
          else
            ...List.generate(_trackingStages.length, (index) {
              final isCompleted = index <= currentIndex;
              final isLast = index == _trackingStages.length - 1;

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    children: [
                      Container(
                        width: 27,
                        height: 27,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isCompleted
                              ? AppColors.primary
                              : AppColors.surfaceLight,
                        ),
                        child: Icon(
                          isCompleted ? Icons.check : Icons.circle_outlined,
                          color: isCompleted
                              ? AppColors.background
                              : AppColors.textSecondary,
                          size: 16,
                        ),
                      ),
                      if (!isLast)
                        Container(
                          width: 2,
                          height: 38,
                          color: index < currentIndex
                              ? AppColors.primary
                              : AppColors.surfaceLight,
                        ),
                    ],
                  ),
                  const SizedBox(width: 14),
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      _trackingStages[index],
                      style: TextStyle(
                        color: isCompleted
                            ? AppColors.textPrimary
                            : AppColors.textSecondary,
                        fontSize: 13,
                        fontWeight: isCompleted
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                ],
              );
            }),

          const SizedBox(height: 10),
          Text(
            'Order progress is based on the latest status saved in your order.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 17,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _infoCard(List<Widget> children) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(children: children),
    );
  }

  Widget _infoRow(String label, String value, {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: isTotal ? 16 : 14,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                color: isTotal ? AppColors.primary : AppColors.textPrimary,
                fontWeight: FontWeight.bold,
                fontSize: isTotal ? 17 : 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
