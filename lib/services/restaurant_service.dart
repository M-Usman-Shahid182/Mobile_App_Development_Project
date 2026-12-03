import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/food_item.dart';
import '../models/menu_product.dart';
import '../models/restaurant_profile.dart';

/// Reads/writes restaurant profiles and menus in Firestore:
/// - restaurants/{restaurantId}
/// - restaurants/{restaurantId}/menu/{itemId}
class RestaurantService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Loads the currently signed-in restaurant owner's restaurant document.
  Future<RestaurantProfile?> currentOwnerRestaurant() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;

    final userDoc = await _db.collection('users').doc(uid).get();
    final restaurantId = userDoc.data()?['restaurantId'] as String?;
    if (restaurantId != null && restaurantId.isNotEmpty) {
      final restDoc = await _db.collection('restaurants').doc(restaurantId).get();
      if (restDoc.exists) return RestaurantProfile.fromDoc(restDoc);
    }

    final query = await _db
        .collection('restaurants')
        .where('ownerUid', isEqualTo: uid)
        .limit(1)
        .get();
    if (query.docs.isEmpty) return null;
    return RestaurantProfile.fromDoc(query.docs.first);
  }

  /// Active restaurants shown to customers on the Home screen.
  Stream<List<RestaurantProfile>> watchActiveRestaurants() => _db
      .collection('restaurants')
      .where('isActive', isEqualTo: true)
      .snapshots()
      .map((s) {
        final list = s.docs.map(RestaurantProfile.fromDoc).toList();
        list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        return list;
      });

  /// All menu items for a restaurant (used in Restaurant Menu Management).
  Stream<List<MenuProduct>> watchMenu(String restaurantId) => _db
      .collection('restaurants')
      .doc(restaurantId)
      .collection('menu')
      .snapshots()
      .map((s) {
        final list = s.docs.map(MenuProduct.fromDoc).toList();
        list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        return list;
      });

  /// In-stock items for a single restaurant, mapped to [FoodItem] for customers.
  Stream<List<FoodItem>> watchAvailableFoodsForRestaurant(RestaurantProfile r) =>
      _db
          .collection('restaurants')
          .doc(r.id)
          .collection('menu')
          .where('inStock', isEqualTo: true)
          .snapshots()
          .map((s) => s.docs
              .map((doc) => _toFoodItem(MenuProduct.fromDoc(doc), r))
              .toList());

  /// Combines in-stock items from every active restaurant in real time.
  /// Avoids requiring a Firestore collectionGroup index.
  Stream<List<FoodItem>> watchAllAvailableFoods() {
    late StreamController<List<FoodItem>> controller;
    StreamSubscription<List<RestaurantProfile>>? restSub;
    final menuSubs = <String, StreamSubscription<List<FoodItem>>>{};
    final perRestaurant = <String, List<FoodItem>>{};

    void emit() {
      if (controller.isClosed) return;
      final combined = <FoodItem>[];
      for (final items in perRestaurant.values) {
        combined.addAll(items);
      }
      combined.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      controller.add(combined);
    }

    controller = StreamController<List<FoodItem>>(
      onListen: () {
        restSub = watchActiveRestaurants().listen(
          (restaurants) {
            final activeIds = restaurants.map((r) => r.id).toSet();

            // Cancel subscriptions for restaurants that were deactivated or removed.
            for (final id in menuSubs.keys.toList()) {
              if (!activeIds.contains(id)) {
                menuSubs.remove(id)?.cancel();
                perRestaurant.remove(id);
              }
            }

            if (restaurants.isEmpty) {
              emit();
              return;
            }

            for (final r in restaurants) {
              if (menuSubs.containsKey(r.id)) continue;
              perRestaurant[r.id] = const [];
              menuSubs[r.id] = watchAvailableFoodsForRestaurant(r).listen(
                (items) {
                  perRestaurant[r.id] = items;
                  emit();
                },
                onError: controller.addError,
              );
            }
          },
          onError: controller.addError,
        );
      },
      onCancel: () async {
        await restSub?.cancel();
        for (final sub in menuSubs.values) {
          await sub.cancel();
        }
        menuSubs.clear();
        perRestaurant.clear();
      },
    );

    return controller.stream;
  }

  FoodItem _toFoodItem(MenuProduct p, RestaurantProfile r) {
    final cats = <String>{p.category};
    if (p.category == 'Burgers' || p.category == 'Loaded Fries' || p.category == 'Starters') {
      cats.add('Fast Food');
    }
    if (r.cuisine.toLowerCase().contains('biryani') || r.cuisine.toLowerCase().contains('desi')) {
      cats.add('Biryani & Desi');
    }
    return FoodItem(
      id: p.id,
      restaurantId: r.id,
      name: p.name,
      restaurant: r.name,
      area: r.address,
      description: p.description,
      price: p.effectivePrice,
      rating: r.rating,
      time: '${p.prepTime}m',
      badge: p.bestseller ? 'Popular' : null,
      categories: cats.toList(),
      emoji: p.emoji,
      imageUrl: p.imageUrl,
      restaurantLat: r.lat,
      restaurantLng: r.lng,
    );
  }

  Future<void> saveMenuItem({
    required String restaurantId,
    required MenuProduct item,
    String? existingId,
  }) async {
    final col = _db.collection('restaurants').doc(restaurantId).collection('menu');
    final data = item.toMap();
    if (existingId == null || existingId.isEmpty) {
      data['createdAt'] = FieldValue.serverTimestamp();
      await col.add(data);
    } else {
      await col.doc(existingId).update(data);
    }
  }

  Future<void> toggleStock(String restaurantId, String itemId, bool inStock) =>
      _db
          .collection('restaurants')
          .doc(restaurantId)
          .collection('menu')
          .doc(itemId)
          .update({'inStock': inStock, 'updatedAt': FieldValue.serverTimestamp()});

  Future<void> deleteMenuItem(String restaurantId, String itemId) =>
      _db.collection('restaurants').doc(restaurantId).collection('menu').doc(itemId).delete();
}
