
const express = require('express');
require('dotenv').config();

// Firebase configuration
const { db } = require('./src/config/firebase');

// Razorpay configuration
const razorpay = require('./src/config/razorpay');

// Authentication middleware
const verifyFirebaseToken = require('./src/middleware/authMiddleware');

// Payment routes
const paymentRoutes = require('./src/routes/payment_routes');

const app = express();
const PORT = process.env.PORT || 5000;

app.use(express.json());

// Backend health check
app.get('/', (req, res) => {
  res.status(200).send('ShopX Backend is running!');
});

// Firebase connection test
app.get('/test-firebase', async (req, res) => {
  try {
    await db.collection('backend_tests').limit(1).get();

    res.status(200).json({
      success: true,
      message: 'Firebase connection successful!',
    });
  } catch (error) {
    console.error('Firebase error:', error.message);

    res.status(500).json({
      success: false,
      message: 'Firebase connection failed',
    });
  }
});

// Firebase authentication test
app.get('/test-auth', verifyFirebaseToken, (req, res) => {
  res.status(200).json({
    success: true,
    message: 'Firebase authentication successful!',
    uid: req.user.uid,
    email: req.user.email || null,
  });
});

// Razorpay payment APIs
app.use('/api/payments', paymentRoutes);

// Start server
app.listen(PORT, () => {
  console.log(`ShopX Backend running on port ${PORT}`);
});
