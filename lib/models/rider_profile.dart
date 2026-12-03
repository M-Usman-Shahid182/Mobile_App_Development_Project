import 'package:cloud_firestore/cloud_firestore.dart';

/// A delivery rider as stored in Firestore: riders/{id}
class RiderProfile {
  final String id;
  final String name;
  final String phone;
  final String vehicle;
  final String plate;
  final double rating;
  final bool available;

  const RiderProfile({
    required this.id,
    required this.name,
    required this.phone,
    required this.vehicle,
    required this.plate,
    required this.rating,
    required this.available,
  });

  factory RiderProfile.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return RiderProfile(
      id: doc.id,
      name: (d['name'] as String?) ?? '',
      phone: (d['phone'] as String?) ?? '',
      vehicle: (d['vehicle'] as String?) ?? '',
      plate: (d['plate'] as String?) ?? '',
      rating: (d['rating'] as num?)?.toDouble() ?? 5.0,
      available: (d['available'] as bool?) ?? true,
    );
  }
}
