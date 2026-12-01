
const express = require('express');
const verifyFirebaseToken = require('../middleware/authMiddleware');

const {
  createPaymentOrder,
  verifyPayment,
} = require('../services/payment_service');

const router = express.Router();

// Create Razorpay payment order.
router.post('/create-order', verifyFirebaseToken, async (req, res) => {
  try {
    const { items, deliveryAddress } = req.body;

    const result = await createPaymentOrder(
      req.user.uid,
      items,
      deliveryAddress
    );

    res.status(201).json({
      success: true,
      message: 'Payment order created.',
      data: result,
    });
  } catch (error) {
    console.error('Create payment order error:', error);

    res.status(400).json({
      success: false,
      message: error.message || 'Unable to create payment order.',
    });
  }
});

// Verify Razorpay payment.
router.post('/verify-payment', verifyFirebaseToken, async (req, res) => {
  try {
    const result = await verifyPayment(req.user.uid, req.body);

    res.status(200).json(result);
  } catch (error) {
    console.error('Payment verification error:', error);

    res.status(400).json({
      success: false,
      message: error.message || 'Payment verification failed.',
    });
  }
});

module.exports = router;
