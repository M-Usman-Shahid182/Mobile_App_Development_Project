import 'package:flutter/material.dart';
import '../models/menu_product.dart';
import '../models/restaurant_profile.dart';
import '../services/restaurant_service.dart';
import '../services/storage_service.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';
import '../widgets/admin_widgets.dart';
import '../widgets/auth_widgets.dart';
import 'item_form_screen.dart';

class MenuManagementScreen extends StatefulWidget {
  const MenuManagementScreen({super.key});

  @override
  State<MenuManagementScreen> createState() => _MenuManagementScreenState();
}

class _MenuManagementScreenState extends State<MenuManagementScreen> {
  final _service = RestaurantService();
  final _search = TextEditingController();
  late Future<RestaurantProfile?> _restaurantFuture;
  Stream<List<MenuProduct>>? _menuStream;
  String? _menuStreamFor;
  String _query = '';
  String _category = 'All';

  @override
  void initState() {
    super.initState();
    _restaurantFuture = _service.currentOwnerRestaurant();
  }

  /// Same stream across rebuilds (every search keystroke rebuilds) unless the restaurant changes.
  Stream<List<MenuProduct>> _menuFor(String restaurantId) {
    if (_menuStream == null || _menuStreamFor != restaurantId) {
      _menuStreamFor = restaurantId;
      _menuStream = _service.watchMenu(restaurantId);
    }
    return _menuStream!;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<MenuProduct> _filter(List<MenuProduct> items) {
    final q = _query.trim().toLowerCase();
    return items.where((p) {
      final matchesCat = _category == 'All' || p.category == _category;
      final matchesQuery =
          q.isEmpty || p.name.toLowerCase().contains(q) || p.sku.toLowerCase().contains(q);
      return matchesCat && matchesQuery;
    }).toList();
  }

  void _msg(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  String _nextSku(List<MenuProduct> items, String restaurantName) {
    var max = 0;
    for (final p in items) {
      final n = int.tryParse(p.sku.split('-').last) ?? 0;
      if (n > max) max = n;
    }
    final prefix = restaurantName
        .replaceAll(RegExp(r'[^A-Za-z]'), '')
        .toUpperCase()
        .padRight(3, 'X')
        .substring(0, 3);
    return '$prefix-${(max + 1).toString().padLeft(2, '0')}';
  }

  Future<void> _toggleStock(RestaurantProfile r, MenuProduct p, bool value) async {
    try {
      await _service.toggleStock(r.id, p.id, value);
    } catch (e) {
      if (mounted) _msg('Could not update stock: $e');
    }
  }

  Future<void> _openForm(RestaurantProfile r, List<MenuProduct> currentItems,
      {MenuProduct? product}) async {
    final result = await Navigator.of(context).push<MenuFormResult>(
      MaterialPageRoute(
        builder: (_) => ItemFormScreen(
          product: product,
          restaurantId: r.id,
          nextSku: _nextSku(currentItems, r.name),
        ),
      ),
    );
    if (result == null || !mounted) return;
    if (result.deleted && product != null) {
      _msg('${product.name} deleted');
    } else if (result.product != null) {
      _msg(product == null
          ? '${result.product!.name} added to the menu'
          : '${result.product!.name} updated');
    }
  }

  Future<void> _confirmDelete(RestaurantProfile r, MenuProduct p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete ${p.name}?'),
        content: const Text('This permanently removes the item from your menu.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) {
      try {
        await _service.deleteMenuItem(r.id, p.id);
        if (p.imageUrl != null) await StorageService().deleteByUrl(p.imageUrl!);
        if (mounted) _msg('${p.name} deleted');
      } catch (e) {
        if (mounted) _msg('Could not delete item: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<RestaurantProfile?>(
      future: _restaurantFuture,
      builder: (context, restSnap) {
        if (restSnap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: AppColors.background,
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final restaurant = restSnap.data;
        if (restaurant == null) {
          return const Scaffold(
            backgroundColor: AppColors.background,
            body: Center(
              child: EmptyState(
                icon: Icons.storefront_outlined,
                title: 'No restaurant linked',
                subtitle: 'Ask the Admin to link this account to a restaurant.',
              ),
            ),
          );
        }

        return StreamBuilder<List<MenuProduct>>(
          stream: _menuFor(restaurant.id),
          builder: (context, snap) {
            final items = snap.data ?? const <MenuProduct>[];
            final list = _filter(items);
            return Scaffold(
              backgroundColor: AppColors.background,
              floatingActionButton: FloatingActionButton.extended(
                onPressed: () => _openForm(restaurant, items),
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                icon: const Icon(Icons.add),
                label: const Text('Add New Item', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
              body: SafeArea(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                  children: [
                    TextField(
                      controller: _search,
                      onChanged: (v) => setState(() => _query = v),
                      decoration: authInputDecoration(
                        hint: 'Search menu items by title or SKU...',
                        icon: Icons.search,
                        fill: Colors.white,
                        suffix: _query.isEmpty
                            ? null
                            : IconButton(
                                icon: const Icon(Icons.close),
                                onPressed: () => setState(() {
                                  _search.clear();
                                  _query = '';
                                }),
                              ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _chips(items),
                    const SizedBox(height: 12),
                    _syncCard(restaurant, items),
                    const SizedBox(height: 12),
                    if (snap.hasError)
                      StreamErrorBox(snap.error!)
                    else if (!snap.hasData)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 48),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (list.isEmpty)
                      const EmptyState(
                        icon: Icons.restaurant_menu,
                        title: 'No menu items yet',
                        subtitle: 'Tap "Add New Item" below to publish dishes for customers.',
                      )
                    else
                      ...list.map((p) => _itemCard(restaurant, items, p)),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _chips(List<MenuProduct> items) {
    final cats = ['All', ...AppStrings.menuCategories];
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: cats.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final c = cats[i];
          final count = c == 'All' ? items.length : items.where((p) => p.category == c).length;
          final selected = c == _category;
          return ChoiceChip(
            label: Text('$c ($count)'),
            selected: selected,
            showCheckmark: selected,
            checkmarkColor: Colors.white,
            selectedColor: AppColors.primary,
            backgroundColor: AppColors.chip,
            side: BorderSide.none,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            labelStyle: TextStyle(
                fontWeight: FontWeight.w600, color: selected ? Colors.white : Colors.black87),
            onSelected: (_) => setState(() => _category = c),
          );
        },
      ),
    );
  }

  Widget _syncCard(RestaurantProfile r, List<MenuProduct> items) {
    final inStock = items.where((p) => p.inStock).length;
    final soldOut = items.length - inStock;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          Container(
            height: 4,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                  colors: [Color(0xFFD70F64), Color(0xFF0B6B3A), Color(0xFFFF8A00)]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(Icons.circle, size: 10, color: AppColors.green),
                    const SizedBox(width: 6),
                    const Text('Live Sync',
                        style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.green)),
                    const Spacer(),
                    const Icon(Icons.cloud_done_outlined, size: 16, color: AppColors.textMuted),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(r.name,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                      color: const Color(0xFFF3EEFA), borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    children: [
                      _statCol('Total Items', '${items.length}', Colors.black87),
                      _statCol('In Stock', '$inStock', AppColors.green),
                      _statCol('Sold Out', '$soldOut', Colors.red.shade700),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: const [
                    Icon(Icons.bolt, size: 16, color: AppColors.primary),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text('Toggling stock updates the customer app in real time.',
                          style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCol(String label, String value, Color color) => Expanded(
        child: Column(
          children: [
            Text(value,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: color)),
            Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
          ],
        ),
      );

  Widget _itemCard(RestaurantProfile r, List<MenuProduct> all, MenuProduct p) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _thumb(p),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(p.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w800)),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                                color: AppColors.chip, borderRadius: BorderRadius.circular(8)),
                            child: Text('SKU: ${p.sku}',
                                style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textMuted)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text('${p.category} • ${formatRs(p.effectivePrice)}',
                          style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary)),
                      const SizedBox(height: 4),
                      Text(p.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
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
                  Switch(value: p.inStock, onChanged: (v) => _toggleStock(r, p, v)),
                  Text(p.inStock ? 'In Stock' : 'Sold Out',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: p.inStock ? AppColors.green : Colors.red.shade700)),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () => _openForm(r, all, product: p),
                    icon: const Icon(Icons.edit_outlined, size: 15, color: AppColors.primary),
                    label: const Text('Edit',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary)),
                  ),
                  TextButton.icon(
                    onPressed: () => _confirmDelete(r, p),
                    icon: Icon(Icons.delete_outline, size: 15, color: Colors.red.shade700),
                    label: Text('Delete',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Colors.red.shade700)),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _emojiThumb(MenuProduct p) => Container(
        color: AppColors.chip,
        alignment: Alignment.center,
        child: Text(p.emoji, style: const TextStyle(fontSize: 38)),
      );

  Widget _thumb(MenuProduct p) => ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 80,
          height: 80,
          child: Stack(
            fit: StackFit.expand,
            children: [
              p.imageUrl != null
                  ? Image.network(
                      p.imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _emojiThumb(p),
                    )
                  : _emojiThumb(p),
              if (!p.inStock)
                Container(
                  color: Colors.white70,
                  alignment: Alignment.center,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                        color: Colors.red.shade700, borderRadius: BorderRadius.circular(4)),
                    child: const Text('Sold Out',
                        style: TextStyle(
                            color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                  ),
                ),
            ],
          ),
        ),
      );
}
