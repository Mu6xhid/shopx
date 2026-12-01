
const { initializeApp, cert, getApps } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');
const { getFirestore } = require('firebase-admin/firestore');

const serviceAccount = require('../../serviceAccountKey.json');

const app = getApps().length
  ? getApps()[0]
  : initializeApp({
      credential: cert(serviceAccount),
    });

const admin = {
  auth: () => getAuth(app),
};

const db = getFirestore(app);

console.log('Firebase Admin initialized successfully!');

module.exports = { admin, db };
