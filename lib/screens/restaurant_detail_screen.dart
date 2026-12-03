import 'package:flutter/material.dart';
import '../models/food_item.dart';
import '../models/restaurant_profile.dart';
import '../services/restaurant_service.dart';
import '../utils/constants.dart';
import '../widgets/admin_widgets.dart';
import '../widgets/cart_helper.dart';
import '../widgets/food_card.dart';

/// Displays a single restaurant's details and its live in-stock menu for customers.
class RestaurantDetailScreen extends StatefulWidget {
  final RestaurantProfile restaurant;
  const RestaurantDetailScreen({super.key, required this.restaurant});

  @override
  State<RestaurantDetailScreen> createState() => _RestaurantDetailScreenState();
}

class _RestaurantDetailScreenState extends State<RestaurantDetailScreen> {
  final _service = RestaurantService();
  // Streams are created once; creating them in build() re-subscribes on every rebuild.
  late final _foodsStream = _service.watchAvailableFoodsForRestaurant(widget.restaurant);
  String _category = 'All';

  @override
  Widget build(BuildContext context) {
    final r = widget.restaurant;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(r.name, style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: StreamBuilder<List<FoodItem>>(
        stream: _foodsStream,
        builder: (context, snap) {
          final items = snap.data ?? const <FoodItem>[];
          final cats = ['All', ...{for (final i in items) ...i.categories}];
          final visible = _category == 'All'
              ? items
              : items.where((i) => i.categories.contains(_category)).toList();

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _headerCard(r),
              const SizedBox(height: 14),
              if (cats.length > 1) ...[
                SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: cats.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final c = cats[i];
                      final selected = c == _category;
                      return ChoiceChip(
                        label: Text(c),
                        selected: selected,
                        showCheckmark: selected,
                        checkmarkColor: Colors.white,
                        selectedColor: AppColors.primary,
                        backgroundColor: AppColors.chip,
                        side: BorderSide.none,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        labelStyle: TextStyle(
                            color: selected ? Colors.white : Colors.black87,
                            fontWeight: FontWeight.w600),
                        onSelected: (_) => setState(() => _category = c),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 14),
              ],
              Row(
                children: [
                  const Text('Menu',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(width: 8),
                  StatusPill('${visible.length} items',
                      bg: const Color(0xFFFCE4EE), fg: AppColors.primary),
                ],
              ),
              const SizedBox(height: 12),
              if (snap.hasError)
                StreamErrorBox(snap.error!)
              else if (!snap.hasData)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (visible.isEmpty)
                const EmptyState(
                  icon: Icons.restaurant_menu,
                  title: 'No items available right now',
                  subtitle: 'Check back soon — the restaurant is updating its menu.',
                )
              else
                ...visible.map(
                  (f) => FoodCard(
                    item: f,
                    onAdd: () => addFoodToCart(context, f),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _headerCard(RestaurantProfile r) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Row(
          children: [
            Container(
              width: 64,
              height: 64,
              alignment: Alignment.center,
              decoration:
                  BoxDecoration(color: AppColors.chip, borderRadius: BorderRadius.circular(14)),
              child: Text(r.emoji, style: const TextStyle(fontSize: 34)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(r.name,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(r.cuisine,
                      style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined,
                          size: 14, color: AppColors.primary),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(r.address,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.star, size: 15, color: AppColors.star),
                      Text(' ${r.rating}  •  ',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                      const Text('✔ 100% Halal',
                          style: TextStyle(fontSize: 12, color: AppColors.green)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}
