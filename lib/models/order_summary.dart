import 'package:cloud_firestore/cloud_firestore.dart';

/// The fields the admin needs from an order: orders/{id}.
/// (Customers and restaurants will write these when orders go live.)
class OrderSummary {
  final String id;
  final String code;
  final String customerName;
  final String restaurantName;
  final int total;
  final String status;
  final String paymentMethod;
  final DateTime? createdAt;

  const OrderSummary({
    required this.id,
    required this.code,
    required this.customerName,
    required this.restaurantName,
    required this.total,
    required this.status,
    required this.paymentMethod,
    this.createdAt,
  });

  factory OrderSummary.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return OrderSummary(
      id: doc.id,
      code: (d['code'] as String?) ?? doc.id,
      customerName: (d['customerName'] as String?) ?? '',
      restaurantName: (d['restaurantName'] as String?) ?? '',
      total: (d['total'] as num?)?.toInt() ?? 0,
      status: (d['status'] as String?) ?? 'placed',
      paymentMethod: (d['paymentMethod'] as String?) ?? '',
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}

/// Order lifecycle, in order.
const orderStatuses = ['placed', 'preparing', 'ready', 'on_the_way', 'delivered', 'rejected'];

String statusLabel(String status) {
  switch (status) {
    case 'placed':
      return 'Placed';
    case 'preparing':
      return 'Preparing';
    case 'ready':
      return 'Ready';
    case 'on_the_way':
      return 'On the way';
    case 'delivered':
      return 'Delivered';
    case 'rejected':
      return 'Rejected';
    default:
      return status;
  }
}
