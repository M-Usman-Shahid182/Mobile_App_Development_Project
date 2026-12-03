import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../utils/constants.dart';

class UserProfileData {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final String addressLabel;
  final String address;
  final double lat;
  final double lng;
  final String note;

  const UserProfileData({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    this.addressLabel = 'Home',
    this.address = 'Sector Y, Phase 3 DHA, Lahore, Punjab',
    this.lat = AppMapDefaults.defaultCustomerLat,
    this.lng = AppMapDefaults.defaultCustomerLng,
    this.note = 'Ring doorbell twice',
  });

  factory UserProfileData.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc, User? authUser) {
    final d = doc.data() ?? {};
    return UserProfileData(
      uid: doc.id,
      name: (d['name'] as String?) ?? authUser?.displayName ?? 'QuickBite User',
      email: (d['email'] as String?) ?? authUser?.email ?? '',
      phone: (d['phone'] as String?) ?? '',
      addressLabel: (d['addressLabel'] as String?) ?? 'Home',
      address: (d['address'] as String?) ?? 'Sector Y, Phase 3 DHA, Lahore, Punjab',
      lat: (d['addressLat'] as num?)?.toDouble() ?? AppMapDefaults.defaultCustomerLat,
      lng: (d['addressLng'] as num?)?.toDouble() ?? AppMapDefaults.defaultCustomerLng,
      note: (d['addressNote'] as String?) ?? '',
    );
  }
}

/// Streams and updates the signed-in customer's Firestore profile & delivery address.
class UserProfileService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Stream<UserProfileData> watchProfile() {
    final user = _auth.currentUser;
    if (user == null) {
      return Stream.value(const UserProfileData(
        uid: '',
        name: 'Guest',
        email: '',
        phone: '',
      ));
    }
    return _db
        .collection('users')
        .doc(user.uid)
        .snapshots()
        .map((doc) => UserProfileData.fromDoc(doc, user));
  }

  Future<UserProfileData> getProfile() async {
    final user = _auth.currentUser;
    if (user == null) {
      return const UserProfileData(uid: '', name: 'Guest', email: '', phone: '');
    }
    final doc = await _db.collection('users').doc(user.uid).get();
    return UserProfileData.fromDoc(doc, user);
  }

  Future<void> saveDeliveryAddress({
    required String label,
    required String address,
    required double lat,
    required double lng,
    String note = '',
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    await _db.collection('users').doc(uid).set({
      'addressLabel': label.trim().isEmpty ? 'Home' : label.trim(),
      'address': address.trim(),
      'addressLat': lat,
      'addressLng': lng,
      'addressNote': note.trim(),
    }, SetOptions(merge: true));
  }
}
