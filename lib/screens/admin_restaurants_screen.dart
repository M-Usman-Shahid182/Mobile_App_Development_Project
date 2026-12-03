import 'package:flutter/material.dart';
import '../models/restaurant_profile.dart';
import '../services/admin_service.dart';
import '../utils/constants.dart';
import '../widgets/admin_widgets.dart';
import 'add_restaurant_screen.dart';

class AdminRestaurantsScreen extends StatefulWidget {
  const AdminRestaurantsScreen({super.key});

  @override
  State<AdminRestaurantsScreen> createState() => _AdminRestaurantsScreenState();
}

class _AdminRestaurantsScreenState extends State<AdminRestaurantsScreen> {
  final _admin = AdminService();
  // Streams are created once; creating them in build() re-subscribes on every rebuild.
  late final _restaurantsStream = _admin.watchRestaurants();

  void _msg(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _add() async {
    final name = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const AddRestaurantScreen()),
    );
    if (name != null && mounted) _msg('$name added');
  }

  Future<void> _toggle(RestaurantProfile r, bool active) async {
    try {
      await _admin.setRestaurantActive(r.id, active);
    } catch (_) {
      if (mounted) _msg('Could not update ${r.name}. Check your connection.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add Restaurant', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: SafeArea(
        child: StreamBuilder<List<RestaurantProfile>>(
          stream: _restaurantsStream,
          builder: (context, snap) {
            final list = snap.data;
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
              children: [
                Row(
                  children: [
                    const Text('Restaurants',
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                    const SizedBox(width: 8),
                    if (list != null)
                      StatusPill('${list.length}',
                          bg: const Color(0xFFFCE4EE), fg: AppColors.primary),
                  ],
                ),
                const SizedBox(height: 12),
                if (snap.hasError)
                  StreamErrorBox(snap.error!)
                else if (list == null)
                  const Padding(
                    padding: EdgeInsets.only(top: 64),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (list.isEmpty)
                  EmptyState(
                    icon: Icons.storefront_outlined,
                    title: 'No restaurants yet',
                    subtitle: 'Add a restaurant to create its owner login and menu space.',
                    action: ElevatedButton(
                      onPressed: _add,
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                      child: const Text('Add Restaurant'),
                    ),
                  )
                else
                  ...list.map(_card),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _card(RestaurantProfile r) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: AppColors.chip, borderRadius: BorderRadius.circular(12)),
                  child: const Text('🍽️', style: TextStyle(fontSize: 26)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(r.name,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      Text(r.cuisine,
                          style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary)),
                      const SizedBox(height: 2),
                      Text(r.address,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                      const SizedBox(height: 2),
                      Text('Owner: ${r.ownerName} • ${r.email}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                  color: const Color(0xFFF8F5FC), borderRadius: BorderRadius.circular(10)),
              child: Row(
                children: [
                  Switch(value: r.isActive, onChanged: (v) => _toggle(r, v)),
                  Text(r.isActive ? 'Active' : 'Disabled',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: r.isActive ? AppColors.green : Colors.red.shade700)),
                  const Spacer(),
                  const Icon(Icons.phone_outlined, size: 14, color: AppColors.textMuted),
                  const SizedBox(width: 4),
                  Text(r.phone,
                      style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                  const SizedBox(width: 6),
                ],
              ),
            ),
          ],
        ),
      );
}
