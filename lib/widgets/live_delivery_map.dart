import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../utils/constants.dart';

/// Displays the restaurant pin, customer drop-off pin, route line, and
/// a simulated moving rider marker based on [progress] (0.0 -> 1.0).
class LiveDeliveryMap extends StatelessWidget {
  final double restaurantLat;
  final double restaurantLng;
  final double customerLat;
  final double customerLng;
  final double progress;
  final String riderLabel;
  final double height;

  const LiveDeliveryMap({
    super.key,
    required this.restaurantLat,
    required this.restaurantLng,
    required this.customerLat,
    required this.customerLng,
    required this.progress,
    required this.riderLabel,
    this.height = 170,
  });

  LatLng get _start => LatLng(restaurantLat, restaurantLng);
  LatLng get _end => LatLng(customerLat, customerLng);

  LatLng get _riderPos {
    final t = progress.clamp(0.0, 1.0);
    return LatLng(
      restaurantLat + (customerLat - restaurantLat) * t,
      restaurantLng + (customerLng - restaurantLng) * t,
    );
  }

  LatLng get _center => LatLng(
        (restaurantLat + customerLat) / 2,
        (restaurantLng + customerLng) / 2,
      );

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Stack(
          children: [
            FlutterMap(
              options: MapOptions(
                initialCenter: _center,
                initialZoom: 12.6,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.pinchZoom | InteractiveFlag.drag,
                ),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.quickbite',
                ),
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: [_start, _end],
                      color: AppColors.primary,
                      strokeWidth: 4,
                    ),
                  ],
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _start,
                      width: 34,
                      height: 34,
                      child: const CircleAvatar(
                        backgroundColor: Color(0xFF2B2B33),
                        child: Icon(Icons.storefront, size: 18, color: Colors.white),
                      ),
                    ),
                    Marker(
                      point: _end,
                      width: 34,
                      height: 34,
                      child: const CircleAvatar(
                        backgroundColor: AppColors.green,
                        child: Icon(Icons.home, size: 18, color: Colors.white),
                      ),
                    ),
                    Marker(
                      point: _riderPos,
                      width: 40,
                      height: 40,
                      child: const CircleAvatar(
                        backgroundColor: AppColors.primary,
                        child: Icon(Icons.delivery_dining, size: 22, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            Positioned(
              left: 8,
              bottom: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFF2B2B33).withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  riderLabel,
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
