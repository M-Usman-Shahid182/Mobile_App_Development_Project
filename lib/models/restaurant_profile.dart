import 'package:cloud_firestore/cloud_firestore.dart';

/// A restaurant as stored in Firestore: restaurants/{id}
class RestaurantProfile {
  final String id;
  final String name;
  final String ownerName;
  final String email;
  final String phone;
  final String address;
  final String cuisine;
  final String ownerUid;
  final double? lat;
  final double? lng;
  final bool isActive;
  final double rating;
  final String? imageUrl;
  final DateTime? createdAt;

  const RestaurantProfile({
    required this.id,
    required this.name,
    required this.ownerName,
    required this.email,
    required this.phone,
    required this.address,
    required this.cuisine,
    required this.ownerUid,
    required this.isActive,
    this.lat,
    this.lng,
    this.rating = 4.8,
    this.imageUrl,
    this.createdAt,
  });

  bool get isMart => cuisine.toLowerCase().contains('mart') || cuisine.toLowerCase().contains('grocery');

  String get emoji {
    final c = cuisine.toLowerCase();
    if (c.contains('mart') || c.contains('grocery')) return '🛒';
    if (c.contains('biryani') || c.contains('desi') || c.contains('karahi')) return '🍛';
    if (c.contains('pizza')) return '🍕';
    if (c.contains('bakery')) return '🥐';
    return '🍔';
  }

  factory RestaurantProfile.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return RestaurantProfile(
      id: doc.id,
      name: (d['name'] as String?) ?? '',
      ownerName: (d['ownerName'] as String?) ?? '',
      email: (d['email'] as String?) ?? '',
      phone: (d['phone'] as String?) ?? '',
      address: (d['address'] as String?) ?? '',
      cuisine: (d['cuisine'] as String?) ?? '',
      ownerUid: (d['ownerUid'] as String?) ?? '',
      lat: (d['lat'] as num?)?.toDouble(),
      lng: (d['lng'] as num?)?.toDouble(),
      isActive: (d['isActive'] as bool?) ?? true,
      rating: (d['rating'] as num?)?.toDouble() ?? 4.8,
      imageUrl: d['imageUrl'] as String?,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}
