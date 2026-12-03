import 'package:flutter/material.dart';
import '../models/food_item.dart';
import '../services/restaurant_service.dart';
import '../services/user_profile_service.dart';
import '../utils/constants.dart';
import '../widgets/admin_widgets.dart';
import '../widgets/cart_helper.dart';
import '../widgets/food_card.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  final _restaurants = RestaurantService();
  final _profileService = UserProfileService();
  // Streams are created once; creating them in build() re-subscribes on every rebuild.
  late final _profileStream = _profileService.watchProfile();
  late final _foodsStream = _restaurants.watchAllAvailableFoods();
  String _query = '';
  String _category = 'All';
  final List<String> _recent = [];

  List<FoodItem> _filter(List<FoodItem> all) {
    final q = _query.trim().toLowerCase();
    return all.where((f) {
      final matchesCat = _category == 'All' || f.categories.contains(_category);
      final matchesQuery = q.isEmpty ||
          f.name.toLowerCase().contains(q) ||
          f.restaurant.toLowerCase().contains(q) ||
          f.description.toLowerCase().contains(q);
      return matchesCat && matchesQuery;
    }).toList();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _setQuery(String value) {
    _controller.text = value;
    _controller.selection = TextSelection.collapsed(offset: value.length);
    setState(() => _query = value);
  }

  void _rememberSearch(String value) {
    final v = value.trim();
    if (v.isEmpty) return;
    setState(() {
      _recent.remove(v);
      _recent.insert(0, v);
      if (_recent.length > 5) _recent.removeLast();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 16,
        title: StreamBuilder<UserProfileData>(
          stream: _profileStream,
          builder: (context, snap) {
            final address = snap.data?.address ?? 'DHA Phase 3, Lahore';
            return Row(
              children: [
                const Icon(Icons.location_on_outlined, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('DELIVERING TO',
                          style: TextStyle(fontSize: 10, color: AppColors.textMuted)),
                      Text(address,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
      body: StreamBuilder<List<FoodItem>>(
        stream: _foodsStream,
        builder: (context, snap) {
          final all = snap.data ?? const <FoodItem>[];
          final cats = [
            'All',
            ...{...AppStrings.categories.where((c) => c != 'All'), ...AppStrings.menuCategories},
          ];
          final results = _filter(all);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextField(
                controller: _controller,
                onChanged: (v) => setState(() => _query = v),
                onSubmitted: _rememberSearch,
                decoration: InputDecoration(
                  hintText: AppStrings.searchHint,
                  prefixIcon: const Icon(Icons.search, color: AppColors.primary),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(icon: const Icon(Icons.close), onPressed: () => _setQuery('')),
                  filled: true,
                  fillColor: AppColors.chip,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 12),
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
                      selectedColor: AppColors.primary,
                      backgroundColor: AppColors.chip,
                      labelStyle: TextStyle(color: selected ? Colors.white : Colors.black87),
                      checkmarkColor: Colors.white,
                      side: BorderSide.none,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      onSelected: (_) => setState(() => _category = c),
                    );
                  },
                ),
              ),
              if (_query.isEmpty && _recent.isNotEmpty) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Icon(Icons.history, size: 16, color: AppColors.textMuted),
                    const SizedBox(width: 6),
                    const Text('RECENT SEARCHES',
                        style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                    const Spacer(),
                    TextButton(
                      onPressed: () => setState(_recent.clear),
                      child: const Text('Clear all', style: TextStyle(color: AppColors.primary)),
                    ),
                  ],
                ),
                ..._recent.map(
                  (r) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                        color: AppColors.chip, borderRadius: BorderRadius.circular(12)),
                    child: ListTile(
                      dense: true,
                      leading: const Icon(Icons.access_time, size: 18),
                      title: Text(r),
                      trailing: IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () => setState(() => _recent.remove(r)),
                      ),
                      onTap: () => _setQuery(r),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  const Icon(Icons.local_fire_department, color: Colors.deepOrange, size: 20),
                  const SizedBox(width: 4),
                  Text(_query.isEmpty ? 'Live Menu Items' : 'Results (${results.length})',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const Spacer(),
                  if (_query.isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                          color: const Color(0xFFE3F6EA), borderRadius: BorderRadius.circular(8)),
                      child: const Text('100% Halal',
                          style: TextStyle(fontSize: 11, color: AppColors.green)),
                    ),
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
              else if (results.isEmpty)
                const EmptyState(
                  icon: Icons.search_off,
                  title: 'No menu items found',
                  subtitle: 'Restaurants need to add in-stock dishes before they appear here.',
                )
              else
                ...results.map((f) => FoodCard(
                      item: f,
                      onAdd: () => addFoodToCart(context, f),
                    )),
            ],
          );
        },
      ),
    );
  }
}
