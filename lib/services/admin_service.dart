import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import '../models/order_summary.dart';
import '../models/restaurant_profile.dart';
import '../models/rider_profile.dart';
import 'auth_service.dart';

/// Everything the admin can do: watch the whole system, add restaurants and riders.
class AdminService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ---------- live data ----------
  Stream<List<RestaurantProfile>> watchRestaurants() =>
      _db.collection('restaurants').snapshots().map((s) {
        final list = s.docs.map(RestaurantProfile.fromDoc).toList();
        list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        return list;
      });

  Stream<List<RiderProfile>> watchRiders() => _db.collection('riders').snapshots().map((s) {
        final list = s.docs.map(RiderProfile.fromDoc).toList();
        list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        return list;
      });

  Stream<List<OrderSummary>> watchOrders() => _db
      .collection('orders')
      .orderBy('createdAt', descending: true)
      .limit(100)
      .snapshots()
      .map((s) => s.docs.map(OrderSummary.fromDoc).toList());

  Future<int> countCustomers() async {
    final snap = await _db.collection('users').where('role', isEqualTo: 'customer').count().get();
    return snap.count ?? 0;
  }

  // ---------- restaurants ----------
  /// Creates the owner's login AND the restaurant. Returns null on success or an error message.
  Future<String?> createRestaurant({
    required String name,
    required String ownerName,
    required String email,
    required String phone,
    required String address,
    required String cuisine,
    required String password,
    required bool sendResetEmail,
    double? lat,
    double? lng,
    String? imageUrl,
  }) async {
    try {
      // A second Firebase app creates the owner's account, so the admin stays signed in.
      final app = await _secondaryApp();
      final secondaryAuth = FirebaseAuth.instanceFor(app: app);
      final cred = await secondaryAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final ownerUid = cred.user!.uid;
      if (sendResetEmail) await secondaryAuth.sendPasswordResetEmail(email: email.trim());
      await secondaryAuth.signOut();

      final restaurantRef = _db.collection('restaurants').doc();
      final batch = _db.batch();
      batch.set(restaurantRef, {
        'name': name.trim(),
        'ownerName': ownerName.trim(),
        'email': email.trim(),
        'phone': phone,
        'address': address.trim(),
        'cuisine': cuisine,
        'ownerUid': ownerUid,
        'lat': lat,
        'lng': lng,
        'imageUrl': imageUrl,
        'isActive': true,
        'createdAt': FieldValue.serverTimestamp(),
      });
      batch.set(_db.collection('users').doc(ownerUid), {
        'name': ownerName.trim(),
        'email': email.trim(),
        'phone': phone,
        'role': 'restaurant',
        'restaurantId': restaurantRef.id,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await batch.commit();
      return null;
    } on FirebaseAuthException catch (e) {
      return AuthService.authMessage(e);
    } on FirebaseException catch (e) {
      return AuthService.firestoreMessage(e);
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }

  Future<void> setRestaurantActive(String id, bool active) =>
      _db.collection('restaurants').doc(id).update({'isActive': active});

  Future<FirebaseApp> _secondaryApp() async {
    const name = 'adminCreateUser';
    try {
      return Firebase.app(name);
    } on FirebaseException {
      return Firebase.initializeApp(name: name, options: Firebase.app().options);
    }
  }

  // ---------- riders ----------
  Future<void> addRider({
    required String name,
    required String phone,
    required String vehicle,
    required String plate,
    double rating = 4.8,
  }) =>
      _db.collection('riders').add({
        'name': name.trim(),
        'phone': phone,
        'vehicle': vehicle.trim(),
        'plate': plate.trim().toUpperCase(),
        'rating': rating,
        'available': true,
        'createdAt': FieldValue.serverTimestamp(),
      });

  Future<void> setRiderAvailable(String id, bool available) =>
      _db.collection('riders').doc(id).update({'available': available});

  Future<void> deleteRider(String id) => _db.collection('riders').doc(id).delete();

  /// Three demo riders so order assignment can be tested.
  Future<void> seedSampleRiders() async {
    const riders = [
      ('Farhan Tariq', '+92 300 1111111', 'Red Honda CG 125', 'LHR-4821', 4.9),
      ('Hamza Shah', '+92 300 2222222', 'White Honda 125', 'LES-1307', 4.8),
      ('Ali Raza', '+92 300 3333333', 'Black Suzuki GS 150', 'LEA-9054', 4.7),
    ];
    final batch = _db.batch();
    for (final r in riders) {
      batch.set(_db.collection('riders').doc(), {
        'name': r.$1,
        'phone': r.$2,
        'vehicle': r.$3,
        'plate': r.$4,
        'rating': r.$5,
        'available': true,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }
}
