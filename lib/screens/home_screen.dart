import 'package:flutter/material.dart';
import '../models/restaurant_profile.dart';
import '../services/restaurant_service.dart';
import '../services/user_profile_service.dart';
import '../utils/constants.dart';
import '../widgets/admin_widgets.dart';
import 'map_picker_screen.dart';
import 'restaurant_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  /// Called when the search bar is tapped -> MainShell switches to Search tab.
  final VoidCallback onSearchTap;
  const HomeScreen({super.key, required this.onSearchTap});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _restaurants = RestaurantService();
  final _profileService = UserProfileService();
  // Streams are created once; creating them in build() re-subscribes on every rebuild.
  late final _restaurantsStream = _restaurants.watchActiveRestaurants();
  late final _profileStream = _profileService.watchProfile();
  bool _foodMode = true;
  String? _selectedCategory;

  static const _cats = [
    ['🍔', 'Burgers'],
    ['🍚', 'Biryani'],
    ['🍕', 'Pizza'],
    ['🧺', 'Groceries'],
    ['🥐', 'Bakery'],
    ['🥤', 'Cold Drinks'],
  ];

  Future<void> _pickAddress(UserProfileData current) async {
    final res = await Navigator.of(context).push<MapPickResult>(
      MaterialPageRoute(
        builder: (_) => MapPickerScreen(
          title: 'Set Delivery Address',
          includeAddressForm: true,
          initialLat: current.lat,
          initialLng: current.lng,
          initialLabel: current.addressLabel,
          initialAddress: current.address,
          initialNote: current.note,
        ),
      ),
    );
    if (res == null) return;
    await _profileService.saveDeliveryAddress(
      label: res.label ?? 'Home',
      address: res.address ?? current.address,
      lat: res.lat,
      lng: res.lng,
      note: res.note ?? '',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: StreamBuilder<List<RestaurantProfile>>(
          stream: _restaurantsStream,
          builder: (context, snap) {
            final all = snap.data ?? const <RestaurantProfile>[];
            final list = all.where((r) {
              if (_foodMode ? r.isMart : !r.isMart) return false;
              if (_selectedCategory != null) {
                return r.cuisine.toLowerCase().contains(_selectedCategory!.toLowerCase());
              }
              return true;
            }).toList();

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _header(),
                const SizedBox(height: 16),
                _searchBar(),
                const SizedBox(height: 16),
                _modeToggle(),
                const SizedBox(height: 16),
                _promoBanner(),
                const SizedBox(height: 20),
                Row(
                  children: [
                    const Text('Popular Categories',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    const Spacer(),
                    if (_selectedCategory != null)
                      TextButton(
                        onPressed: () => setState(() => _selectedCategory = null),
                        child: const Text('Show all', style: TextStyle(color: AppColors.primary)),
                      ),
                  ],
                ),
                SizedBox(
                  height: 92,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _cats.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (_, i) {
                      final label = _cats[i][1];
                      final active = _selectedCategory == label;
                      return GestureDetector(
                        onTap: () => setState(
                            () => _selectedCategory = active ? null : label),
                        child: Column(
                          children: [
                            Container(
                              width: 62,
                              height: 62,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: active ? const Color(0xFFFCE4EE) : Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: active
                                    ? Border.all(color: AppColors.primary, width: 1.5)
                                    : null,
                              ),
                              child: Text(_cats[i][0], style: const TextStyle(fontSize: 28)),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              label,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: active ? FontWeight.w700 : FontWeight.normal,
                                color: active ? AppColors.primary : Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                const Text('Restaurants & Outlets',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                if (snap.hasError)
                  StreamErrorBox(snap.error!)
                else if (!snap.hasData)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (list.isEmpty)
                  const EmptyState(
                    icon: Icons.storefront_outlined,
                    title: 'No restaurants available here',
                    subtitle: 'Ask the Admin to add active restaurants or clear your category filter.',
                  )
                else
                  ...list.map(_restaurantCard),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _header() => StreamBuilder<UserProfileData>(
        stream: _profileStream,
        builder: (context, snap) {
          final p = snap.data ??
              const UserProfileData(uid: '', name: 'QuickBite', email: '', phone: '');
          return Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                    color: AppColors.primary, borderRadius: BorderRadius.circular(10)),
                child: Image.asset('assets/images/logo.png', width: 24, height: 24),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  onTap: () => _pickAddress(p),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(p.address,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 14, fontWeight: FontWeight.w700)),
                          ),
                          const Icon(Icons.keyboard_arrow_down,
                              size: 18, color: AppColors.primary),
                        ],
                      ),
                      Text('${p.addressLabel} • Tap to pick on map',
                          style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const CircleAvatar(
                backgroundColor: AppColors.primary,
                child: Icon(Icons.person, color: Colors.white),
              ),
            ],
          );
        },
      );

  Widget _searchBar() => GestureDetector(
        onTap: widget.onSearchTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
          child: Row(
            children: const [
              Icon(Icons.search, color: AppColors.textMuted),
              SizedBox(width: 10),
              Expanded(
                child: Text(AppStrings.searchHint,
                    style: TextStyle(color: AppColors.textMuted),
                    overflow: TextOverflow.ellipsis),
              ),
              Icon(Icons.tune, color: AppColors.textMuted),
            ],
          ),
        ),
      );

  Widget _modeToggle() => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: AppColors.chip, borderRadius: BorderRadius.circular(12)),
        child: Row(
          children: [
            _toggleBtn('🍔  Food Delivery', true),
            _toggleBtn('🛒  Mart & Grocery', false),
          ],
        ),
      );

  Widget _toggleBtn(String label, bool food) {
    final selected = _foodMode == food;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _foodMode = food),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
              color: selected ? AppColors.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(10)),
          child: Text(label,
              style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : AppColors.textMuted)),
        ),
      ),
    );
  }

  Widget _promoBanner() => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFFD70F64), Color(0xFF9B0B4A)]),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text('NEW MEMBER DEAL',
                      style: TextStyle(color: Colors.white70, fontSize: 11)),
                  SizedBox(height: 4),
                  Text('Flat 40% OFF',
                      style: TextStyle(
                          color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                  SizedBox(height: 4),
                  Text('On your first Lahore order. Use code QUICK40',
                      style: TextStyle(color: Colors.white, fontSize: 12)),
                ],
              ),
            ),
            ElevatedButton(
              onPressed: widget.onSearchTap,
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white, foregroundColor: AppColors.primary),
              child: const Text('Order →'),
            ),
          ],
        ),
      );

  Widget _emojiBanner(RestaurantProfile r) => Container(
        alignment: Alignment.center,
        color: const Color(0xFFF3EEFA),
        child: Text(r.emoji, style: const TextStyle(fontSize: 64)),
      );

  Widget _restaurantCard(RestaurantProfile r) => GestureDetector(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => RestaurantDetailScreen(restaurant: r)),
        ),
        child: Container(
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  SizedBox(
                    height: 140,
                    width: double.infinity,
                    child: r.imageUrl != null && r.imageUrl!.isNotEmpty
                        ? Image.network(
                            r.imageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => _emojiBanner(r),
                          )
                        : _emojiBanner(r),
                  ),
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text('25-30 min',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(r.name,
                              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                        ),
                        const Icon(Icons.star, size: 16, color: AppColors.star),
                        Text(' ${r.rating}', style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text('${r.cuisine} • ${r.address}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text('Rs. ${AppFees.delivery} Delivery',
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary)),
                        const SizedBox(width: 8),
                        const Text('✔ Halal',
                            style: TextStyle(fontSize: 12, color: AppColors.green)),
                        const Spacer(),
                        const Text('Tap to view menu →',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}
