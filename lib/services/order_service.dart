import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/cart_item.dart';
import '../models/rider_profile.dart';
import '../utils/constants.dart';

/// Live order model used across Customer Orders and Kitchen Terminal.
class LiveOrder {
  final String id;
  final String code;
  final String customerId;
  final String customerName;
  final String customerPhone;
  final String restaurantId;
  final String restaurantName;
  final String restaurantAddress;
  final double? restaurantLat;
  final double? restaurantLng;
  final String deliveryAddress;
  final double? deliveryLat;
  final double? deliveryLng;
  final String? deliveryNote;
  final List<LiveOrderItem> items;
  final int subtotal;
  final int deliveryFee;
  final int platformFee;
  final int total;
  final String paymentMethod;
  final String paymentTag;
  final String status; // placed | preparing | ready | on_the_way | delivered | rejected
  final int prepMinutes;
  final String? pin;
  final String? riderId;
  final String? riderName;
  final String? riderPhone;
  final String? riderVehicle;
  final String? riderPlate;
  final double? riderRating;
  final String riderStatus;
  final DateTime? createdAt;
  final DateTime? acceptedAt;
  final DateTime? pickedUpAt;
  final DateTime? deliveredAt;

  const LiveOrder({
    required this.id,
    required this.code,
    required this.customerId,
    required this.customerName,
    required this.customerPhone,
    required this.restaurantId,
    required this.restaurantName,
    required this.restaurantAddress,
    required this.deliveryAddress,
    required this.items,
    required this.subtotal,
    required this.deliveryFee,
    required this.platformFee,
    required this.total,
    required this.paymentMethod,
    required this.paymentTag,
    required this.status,
    required this.prepMinutes,
    required this.riderStatus,
    this.restaurantLat,
    this.restaurantLng,
    this.deliveryLat,
    this.deliveryLng,
    this.deliveryNote,
    this.pin,
    this.riderId,
    this.riderName,
    this.riderPhone,
    this.riderVehicle,
    this.riderPlate,
    this.riderRating,
    this.createdAt,
    this.acceptedAt,
    this.pickedUpAt,
    this.deliveredAt,
  });

  int get itemCount => items.fold(0, (s, i) => s + i.quantity);
  bool get isActive =>
      status == 'placed' || status == 'preparing' || status == 'ready' || status == 'on_the_way';

  factory LiveOrder.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    final rawItems = (d['items'] as List?) ?? const [];
    return LiveOrder(
      id: doc.id,
      code: (d['code'] as String?) ?? '#${doc.id.substring(0, min(6, doc.id.length)).toUpperCase()}',
      customerId: (d['customerId'] as String?) ?? '',
      customerName: (d['customerName'] as String?) ?? 'Customer',
      customerPhone: (d['customerPhone'] as String?) ?? '',
      restaurantId: (d['restaurantId'] as String?) ?? '',
      restaurantName: (d['restaurantName'] as String?) ?? '',
      restaurantAddress: (d['restaurantAddress'] as String?) ?? '',
      restaurantLat: (d['restaurantLat'] as num?)?.toDouble(),
      restaurantLng: (d['restaurantLng'] as num?)?.toDouble(),
      deliveryAddress: (d['deliveryAddress'] as String?) ?? '',
      deliveryLat: (d['deliveryLat'] as num?)?.toDouble(),
      deliveryLng: (d['deliveryLng'] as num?)?.toDouble(),
      deliveryNote: d['deliveryNote'] as String?,
      items: rawItems
          .whereType<Map>()
          .map((m) => LiveOrderItem.fromMap(Map<String, dynamic>.from(m)))
          .toList(),
      subtotal: (d['subtotal'] as num?)?.toInt() ?? 0,
      deliveryFee: (d['deliveryFee'] as num?)?.toInt() ?? 0,
      platformFee: (d['platformFee'] as num?)?.toInt() ?? 0,
      total: (d['total'] as num?)?.toInt() ?? 0,
      paymentMethod: (d['paymentMethod'] as String?) ?? 'Cash on Delivery (COD)',
      paymentTag: (d['paymentTag'] as String?) ?? 'COD',
      status: (d['status'] as String?) ?? 'placed',
      prepMinutes: (d['prepMinutes'] as num?)?.toInt() ?? 20,
      pin: d['pin'] as String?,
      riderId: d['riderId'] as String?,
      riderName: d['riderName'] as String?,
      riderPhone: d['riderPhone'] as String?,
      riderVehicle: d['riderVehicle'] as String?,
      riderPlate: d['riderPlate'] as String?,
      riderRating: (d['riderRating'] as num?)?.toDouble(),
      riderStatus: (d['riderStatus'] as String?) ?? 'Waiting for restaurant confirmation',
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
      acceptedAt: (d['acceptedAt'] as Timestamp?)?.toDate(),
      pickedUpAt: (d['pickedUpAt'] as Timestamp?)?.toDate(),
      deliveredAt: (d['deliveredAt'] as Timestamp?)?.toDate(),
    );
  }
}

class LiveOrderItem {
  final String name;
  final int price;
  final int quantity;
  final String emoji;

  const LiveOrderItem({
    required this.name,
    required this.price,
    required this.quantity,
    this.emoji = '🍔',
  });

  int get lineTotal => price * quantity;

  factory LiveOrderItem.fromMap(Map<String, dynamic> m) => LiveOrderItem(
        name: (m['name'] as String?) ?? '',
        price: (m['price'] as num?)?.toInt() ?? 0,
        quantity: (m['quantity'] as num?)?.toInt() ?? 1,
        emoji: (m['emoji'] as String?) ?? '🍔',
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'price': price,
        'quantity': quantity,
        'emoji': emoji,
      };
}

/// Manages live orders and atomic random rider assignment in Firestore.
class OrderService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final _random = Random.secure();

  Stream<List<LiveOrder>> watchCustomerOrders() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return const Stream.empty();
    return _db
        .collection('orders')
        .where('customerId', isEqualTo: uid)
        .snapshots()
        .map((s) {
          final list = s.docs.map(LiveOrder.fromDoc).toList();
          list.sort((a, b) =>
              (b.createdAt ?? DateTime(2000)).compareTo(a.createdAt ?? DateTime(2000)));
          return list;
        });
  }

  Stream<List<LiveOrder>> watchRestaurantOrders(String restaurantId) => _db
      .collection('orders')
      .where('restaurantId', isEqualTo: restaurantId)
      .snapshots()
      .map((s) {
        final list = s.docs.map(LiveOrder.fromDoc).toList();
        list.sort((a, b) =>
            (b.createdAt ?? DateTime(2000)).compareTo(a.createdAt ?? DateTime(2000)));
        return list;
      });

  /// Creates a new order document from the customer's cart. Returns order code.
  Future<String> placeOrder({
    required String restaurantId,
    required String restaurantName,
    required String restaurantAddress,
    double? restaurantLat,
    double? restaurantLng,
    required List<CartItem> items,
    required int subtotal,
    required int deliveryFee,
    required int platformFee,
    required int total,
    required String paymentMethod,
    required String paymentTag,
    required String deliveryAddress,
    double? deliveryLat,
    double? deliveryLng,
    String? deliveryNote,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Not signed in');

    final userSnap = await _db.collection('users').doc(user.uid).get();
    final userData = userSnap.data() ?? {};
    final customerName = (userData['name'] as String?) ?? user.displayName ?? 'Customer';
    final customerPhone = (userData['phone'] as String?) ?? '';

    // Fill restaurant coordinates from Firestore if the cart didn't carry them.
    var rLat = restaurantLat;
    var rLng = restaurantLng;
    var rAddr = restaurantAddress;
    if (restaurantId.isNotEmpty && (rLat == null || rLng == null)) {
      final restDoc = await _db.collection('restaurants').doc(restaurantId).get();
      final rd = restDoc.data();
      if (rd != null) {
        rLat ??= (rd['lat'] as num?)?.toDouble();
        rLng ??= (rd['lng'] as num?)?.toDouble();
        if (rAddr.isEmpty) rAddr = (rd['address'] as String?) ?? '';
      }
    }

    final code = '#QB-${1000 + _random.nextInt(9000)}';
    final pin = '${1000 + _random.nextInt(9000)}';

    await _db.collection('orders').add({
      'code': code,
      'customerId': user.uid,
      'customerName': customerName,
      'customerPhone': customerPhone,
      'restaurantId': restaurantId,
      'restaurantName': restaurantName,
      'restaurantAddress': rAddr,
      'restaurantLat': rLat ?? AppMapDefaults.defaultLat,
      'restaurantLng': rLng ?? AppMapDefaults.defaultLng,
      'deliveryAddress': deliveryAddress,
      'deliveryLat': deliveryLat ?? AppMapDefaults.defaultCustomerLat,
      'deliveryLng': deliveryLng ?? AppMapDefaults.defaultCustomerLng,
      'deliveryNote': (deliveryNote ?? '').trim().isEmpty ? null : deliveryNote!.trim(),
      'items': items
          .map((c) => LiveOrderItem(
                name: c.food.name,
                price: c.food.price,
                quantity: c.quantity,
                emoji: c.food.emoji,
              ).toMap())
          .toList(),
      'subtotal': subtotal,
      'deliveryFee': deliveryFee,
      'platformFee': platformFee,
      'total': total,
      'paymentMethod': paymentMethod,
      'paymentTag': paymentTag,
      'status': 'placed',
      'prepMinutes': 20,
      'pin': pin,
      'riderStatus': 'QuickBite Rider searching near $rAddr',
      'createdAt': FieldValue.serverTimestamp(),
    });
    return code;
  }

  /// Accepts an order and atomically assigns a random available rider in a transaction.
  /// Returns the assigned rider's name, or null if all riders were busy.
  Future<String?> acceptOrder(LiveOrder order) async {
    final availableSnap =
        await _db.collection('riders').where('available', isEqualTo: true).get();

    final candidates = availableSnap.docs.map(RiderProfile.fromDoc).toList()
      ..shuffle(_random);

    String? assignedName;
    final orderRef = _db.collection('orders').doc(order.id);

    for (final candidate in candidates) {
      final riderRef = _db.collection('riders').doc(candidate.id);
      final ok = await _db.runTransaction<bool>((tx) async {
        final riderDoc = await tx.get(riderRef);
        final isFree = (riderDoc.data()?['available'] as bool?) ?? false;
        if (!isFree) return false;

        tx.update(riderRef, {'available': false, 'currentOrderId': order.id});
        tx.update(orderRef, {
          'status': 'preparing',
          'acceptedAt': FieldValue.serverTimestamp(),
          'riderId': candidate.id,
          'riderName': candidate.name,
          'riderPhone': candidate.phone,
          'riderVehicle': candidate.vehicle,
          'riderPlate': candidate.plate,
          'riderRating': candidate.rating,
          'riderStatus': 'Assigned • ${candidate.vehicle} (${candidate.plate})',
        });
        return true;
      });
      if (ok) {
        assignedName = candidate.name;
        break;
      }
    }

    if (assignedName == null) {
      await orderRef.update({
        'status': 'preparing',
        'acceptedAt': FieldValue.serverTimestamp(),
        'riderStatus': 'Searching for available rider...',
      });
    }
    return assignedName;
  }

  /// Attempts to assign an available rider to an already-accepted order that had none.
  Future<String?> retryAssignRider(LiveOrder order) async {
    if (order.riderId != null) return order.riderName;
    final availableSnap =
        await _db.collection('riders').where('available', isEqualTo: true).get();
    final candidates = availableSnap.docs.map(RiderProfile.fromDoc).toList()
      ..shuffle(_random);

    final orderRef = _db.collection('orders').doc(order.id);
    for (final candidate in candidates) {
      final riderRef = _db.collection('riders').doc(candidate.id);
      final ok = await _db.runTransaction<bool>((tx) async {
        final riderDoc = await tx.get(riderRef);
        if ((riderDoc.data()?['available'] as bool?) != true) return false;
        tx.update(riderRef, {'available': false, 'currentOrderId': order.id});
        tx.update(orderRef, {
          'riderId': candidate.id,
          'riderName': candidate.name,
          'riderPhone': candidate.phone,
          'riderVehicle': candidate.vehicle,
          'riderPlate': candidate.plate,
          'riderRating': candidate.rating,
          'riderStatus': 'Assigned • ${candidate.vehicle} (${candidate.plate})',
        });
        return true;
      });
      if (ok) return candidate.name;
    }
    return null;
  }

  Future<void> markReady(LiveOrder order) => _db.collection('orders').doc(order.id).update({
        'status': 'ready',
        'readyAt': FieldValue.serverTimestamp(),
        'riderStatus': order.riderName != null
            ? 'At collection pickup counter now'
            : 'Ready for pickup • searching for rider',
      });

  Future<void> handoverToRider(LiveOrder order) =>
      _db.collection('orders').doc(order.id).update({
        'status': 'on_the_way',
        'pickedUpAt': FieldValue.serverTimestamp(),
        'riderStatus': 'On the way to ${order.deliveryAddress}',
      });

  /// Marks an order delivered and frees its assigned rider in a transaction.
  Future<void> markDelivered(LiveOrder order) async {
    final orderRef = _db.collection('orders').doc(order.id);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(orderRef);
      final d = snap.data();
      if (d == null) return;
      final riderId = d['riderId'] as String?;
      tx.update(orderRef, {
        'status': 'delivered',
        'deliveredAt': FieldValue.serverTimestamp(),
        'riderStatus': 'Delivered',
      });
      if (riderId != null && riderId.isNotEmpty) {
        tx.update(_db.collection('riders').doc(riderId), {
          'available': true,
          'currentOrderId': FieldValue.delete(),
        });
      }
    });
  }

  Future<void> rejectOrder(LiveOrder order) async {
    final orderRef = _db.collection('orders').doc(order.id);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(orderRef);
      final riderId = snap.data()?['riderId'] as String?;
      tx.update(orderRef, {
        'status': 'rejected',
        'riderStatus': 'Order declined by restaurant',
      });
      if (riderId != null && riderId.isNotEmpty) {
        tx.update(_db.collection('riders').doc(riderId), {
          'available': true,
          'currentOrderId': FieldValue.delete(),
        });
      }
    });
  }
}
