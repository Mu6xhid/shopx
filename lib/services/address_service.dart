import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/address_model.dart';

class AddressService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get _userId {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please login to manage your addresses.');
    }

    return user.uid;
  }

  CollectionReference<Map<String, dynamic>> get _addressCollection {
    return _firestore.collection('users').doc(_userId).collection('addresses');
  }

  // Add a new address
  Future<void> addAddress(AddressModel address) async {
    final document = _addressCollection.doc();

    await document.set(address.toMap());
  }

  // Get all saved addresses
  Future<List<AddressModel>> getAddresses() async {
    final snapshot = await _addressCollection.get();

    return snapshot.docs.map((doc) {
      return AddressModel.fromMap(doc.id, doc.data());
    }).toList();
  }

  // Delete an address
  Future<void> deleteAddress(String addressId) async {
    await _addressCollection.doc(addressId).delete();
  }
}
