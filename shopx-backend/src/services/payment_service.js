
const crypto = require('crypto');
const razorpay = require('../config/razorpay');
const { db } = require('../config/firebase');

const CURRENCY = 'USD';
const FREE_SHIPPING_THRESHOLD = 50;
const SHIPPING_FEE = 2;

// Fetch trusted product information from Fake Store API.
async function getProduct(productId) {
  const response = await fetch(
    `https://fakestoreapi.com/products/${productId}`
  );

  if (!response.ok) {
    throw new Error(`Unable to retrieve product ${productId}`);
  }

  return response.json();
}

// Calculate order totals on the backend.
async function calculateOrder(items) {
  if (!Array.isArray(items) || items.length === 0) {
    throw new Error('Your cart is empty.');
  }

  if (items.length > 50) {
    throw new Error('Too many products in one order.');
  }

  const verifiedItems = [];
  let subtotal = 0;

  for (const item of items) {
    const productId = Number(item.productId);
    const quantity = Number(item.quantity);

    if (
      !Number.isInteger(productId) ||
      productId <= 0 ||
      !Number.isInteger(quantity) ||
      quantity < 1 ||
      quantity > 20
    ) {
      throw new Error('Invalid product ID or quantity.');
    }

    const product = await getProduct(productId);
    const price = Number(product.price);

    if (!Number.isFinite(price) || price < 0) {
      throw new Error('Invalid product price.');
    }

    const totalPrice = Math.round(price * 100) / 100;

    subtotal += totalPrice * quantity;

    verifiedItems.push({
      productId: product.id,
      title: product.title,
      image: product.image,
      price,
      quantity,
      totalPrice: Math.round(totalPrice * quantity * 100) / 100,
    });
  }

  subtotal = Math.round(subtotal * 100) / 100;

  const shippingFee =
    subtotal >= FREE_SHIPPING_THRESHOLD ? 0 : SHIPPING_FEE;

  const total = Math.round((subtotal + shippingFee) * 100) / 100;

  return {
    items: verifiedItems,
    subtotal,
    shippingFee,
    total,
    amountInCents: Math.round(total * 100),
  };
}

// Create a pending ShopX order and Razorpay order.
async function createPaymentOrder(userId, items, address) {
  const requiredAddressFields = [
    'fullName',
    'phone',
    'addressLine1',
    'city',
    'state',
    'postalCode',
    'country',
  ];

  for (const field of requiredAddressFields) {
    if (
      typeof address?.[field] !== 'string' ||
      !address[field].trim()
    ) {
      throw new Error(`Invalid delivery address: ${field}`);
    }
  }

  const calculated = await calculateOrder(items);

  const orderDocument = db.collection('orders').doc();

  const razorpayOrder = await razorpay.orders.create({
    amount: calculated.amountInCents,
    currency: CURRENCY,
    receipt: `shopx_${orderDocument.id}`.substring(0, 40),
    notes: {
      firebaseUserId: userId,
      shopxOrderId: orderDocument.id,
    },
  });

  await orderDocument.set({
    userId,
    items: calculated.items,
    deliveryAddress: address,
    subtotal: calculated.subtotal,
    shippingFee: calculated.shippingFee,
    total: calculated.total,
    currency: CURRENCY,
    paymentMethod: 'Razorpay',
    paymentStatus: 'Pending',
    orderStatus: 'Pending Payment',
    razorpayOrderId: razorpayOrder.id,
    createdAt: new Date(),
  });

  return {
    shopxOrderId: orderDocument.id,
    razorpayOrderId: razorpayOrder.id,
    amount: razorpayOrder.amount,
    currency: razorpayOrder.currency,
    keyId: process.env.RAZORPAY_KEY_ID,
  };
}

// Verify Razorpay's payment signature and actual payment status.
async function verifyPayment(userId, data) {
  const {
    shopxOrderId,
    razorpayOrderId,
    razorpayPaymentId,
    razorpaySignature,
  } = data;

  if (
    !shopxOrderId ||
    !razorpayOrderId ||
    !razorpayPaymentId ||
    !razorpaySignature
  ) {
    throw new Error('Payment verification details are incomplete.');
  }

  const orderRef = db.collection('orders').doc(shopxOrderId);
  const orderSnapshot = await orderRef.get();

  if (!orderSnapshot.exists) {
    throw new Error('ShopX order not found.');
  }

  const order = orderSnapshot.data();

  if (order.userId !== userId) {
    throw new Error('You cannot verify another customer’s order.');
  }

  if (order.razorpayOrderId !== razorpayOrderId) {
    throw new Error('Razorpay order ID mismatch.');
  }

  if (order.paymentStatus === 'Paid') {
    return {
      success: true,
      message: 'Payment already verified.',
      shopxOrderId,
    };
  }

  const expectedSignature = crypto
    .createHmac('sha256', process.env.RAZORPAY_KEY_SECRET)
    .update(`${razorpayOrderId}|${razorpayPaymentId}`)
    .digest('hex');

  const received = Buffer.from(razorpaySignature, 'hex');
  const expected = Buffer.from(expectedSignature, 'hex');

  if (
    received.length !== expected.length ||
    !crypto.timingSafeEqual(received, expected)
  ) {
    throw new Error('Invalid payment signature.');
  }

  // Independently retrieve payment details from Razorpay.
  const payment = await razorpay.payments.fetch(razorpayPaymentId);

  if (
    payment.order_id !== razorpayOrderId ||
    payment.status !== 'captured' ||
    payment.amount !== Math.round(order.total * 100) ||
    payment.currency !== CURRENCY
  ) {
    throw new Error('Payment is not successfully captured.');
  }

  await orderRef.update({
    paymentStatus: 'Paid',
    orderStatus: 'Placed',
    razorpayPaymentId,
    paidAt: new Date(),
  });

  return {
    success: true,
    message: 'Payment verified successfully.',
    shopxOrderId,
  };
}

module.exports = {
  createPaymentOrder,
  verifyPayment,
};
