import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/cart_item.dart';
import '../services/cart_service.dart';
import '../services/order_service.dart';
import '../services/user_profile_service.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';
import 'map_picker_screen.dart';

class CartScreen extends StatefulWidget {
  /// Back arrow / "Browse food" -> MainShell switches to the Home tab.
  final VoidCallback onBack;
  final VoidCallback? onOrderPlaced;
  const CartScreen({super.key, required this.onBack, this.onOrderPlaced});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _profileService = UserProfileService();
  // Streams are created once; creating them in build() re-subscribes on every rebuild.
  late final _profileStream = _profileService.watchProfile();
  final _orderService = OrderService();
  int _payment = 0; // 0 = COD, 1 = EasyPaisa / JazzCash
  bool _placing = false;

  static const _methodNames = ['Cash on Delivery (COD)', 'EasyPaisa / JazzCash'];
  static const _methodTags = ['COD', 'EasyPaisa'];
  static const _methodSubtitles = ['Pay in PKR at your doorstep', 'Instant mobile wallet checkout'];
  static const _methodIcons = [Icons.payments_outlined, Icons.account_balance_wallet_outlined];

  Future<void> _changeAddress(UserProfileData profile) async {
    final res = await Navigator.of(context).push<MapPickResult>(
      MaterialPageRoute(
        builder: (_) => MapPickerScreen(
          title: 'Delivery Location',
          includeAddressForm: true,
          initialLat: profile.lat,
          initialLng: profile.lng,
          initialLabel: profile.addressLabel,
          initialAddress: profile.address,
          initialNote: profile.note,
        ),
      ),
    );
    if (res == null) return;
    await _profileService.saveDeliveryAddress(
      label: res.label ?? 'Home',
      address: res.address ?? profile.address,
      lat: res.lat,
      lng: res.lng,
      note: res.note ?? '',
    );
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartService>();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: widget.onBack),
        title: const Text('Checkout', style: TextStyle(fontWeight: FontWeight.w600)),
      ),
      body: cart.isEmpty
          ? _emptyState()
          : StreamBuilder<UserProfileData>(
              stream: _profileStream,
              builder: (context, snap) {
                final profile = snap.data ??
                    const UserProfileData(uid: '', name: '', email: '', phone: '');
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _titleRow(cart),
                    const SizedBox(height: 12),
                    _restaurantCard(cart),
                    const SizedBox(height: 12),
                    ...cart.items.map((c) => _itemCard(cart, c)),
                    _deliveryCard(profile),
                    const SizedBox(height: 12),
                    _paymentCard(),
                    const SizedBox(height: 12),
                    _billCard(cart),
                    const SizedBox(height: 12),
                    _guaranteeBanner(),
                  ],
                );
              },
            ),
      // Pinned above the main bottom navigation bar.
      bottomNavigationBar: cart.isEmpty ? null : _placeOrderBar(cart),
    );
  }

  // ---------- empty ----------
  Widget _emptyState() => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.shopping_bag_outlined, size: 72, color: AppColors.textMuted),
            const SizedBox(height: 12),
            const Text('Your cart is empty',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            const Text('Add something tasty from Home or Search',
                style: TextStyle(color: AppColors.textMuted)),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: widget.onBack,
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary, foregroundColor: Colors.white),
              child: const Text('Browse food'),
            ),
          ],
        ),
      );

  // ---------- header + restaurant ----------
  Widget _titleRow(CartService cart) => Row(
        children: [
          const Text('My Cart', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
                color: const Color(0xFFFCE4EE), borderRadius: BorderRadius.circular(10)),
            child: Text('${cart.itemCount} Items',
                style: const TextStyle(
                    fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.primary)),
          ),
          const Spacer(),
          TextButton.icon(
            onPressed: () => _confirmClear(cart),
            icon: const Icon(Icons.delete_outline, size: 16, color: AppColors.primary),
            label: const Text('Clear Cart',
                style: TextStyle(fontSize: 13, color: AppColors.primary)),
          ),
        ],
      );

  Future<void> _confirmClear(CartService cart) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear cart?'),
        content: const Text('All items will be removed from your cart.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Clear')),
        ],
      ),
    );
    if (ok == true) cart.clear();
  }

  Widget _restaurantCard(CartService cart) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
        child: Row(
          children: [
            _emojiBox(cart.items.first.food.emoji, 48),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(cart.restaurantName!,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.verified, size: 16, color: AppColors.green),
                    ],
                  ),
                  Text(cart.restaurantArea!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                  color: AppColors.chip, borderRadius: BorderRadius.circular(12)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.access_time, size: 13, color: AppColors.primary),
                  SizedBox(width: 4),
                  Text(AppStrings.defaultEta,
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _emojiBox(String emoji, double size) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
            color: AppColors.chip, borderRadius: BorderRadius.circular(10)),
        child: Text(emoji, style: TextStyle(fontSize: size * 0.5)),
      );

  // ---------- one cart item ----------
  Widget _itemCard(CartService cart, CartItem c) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
        child: Row(
          children: [
            _emojiBox(c.food.emoji, 64),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(c.food.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(c.food.area,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                  const SizedBox(height: 8),
                  Text(formatRs(c.total),
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.primary)),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                InkWell(
                  onTap: () => cart.remove(c),
                  child: const Icon(Icons.close, size: 18, color: AppColors.textMuted),
                ),
                const SizedBox(height: 12),
                _stepper(cart, c),
              ],
            ),
          ],
        ),
      );

  Widget _stepper(CartService cart, CartItem c) => Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
            color: AppColors.chip, borderRadius: BorderRadius.circular(20)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: () => cart.decrease(c),
              child: const Padding(
                  padding: EdgeInsets.all(4), child: Icon(Icons.remove, size: 16)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text('${c.quantity}', style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
            InkWell(
              onTap: () => cart.increase(c),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration:
                    const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                child: const Icon(Icons.add, size: 16, color: Colors.white),
              ),
            ),
          ],
        ),
      );

  // ---------- delivery + payment ----------
  Widget _deliveryCard(UserProfileData profile) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text('DELIVERY LOCATION',
                    style: TextStyle(
                        fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textMuted)),
                const Spacer(),
                GestureDetector(
                  onTap: () => _changeAddress(profile),
                  child: const Text('Change on Map',
                      style: TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.primary)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CircleAvatar(
                  backgroundColor: Color(0xFFFCE4EE),
                  child: Icon(Icons.location_on, color: AppColors.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(profile.addressLabel,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(profile.address,
                          style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                      if (profile.note.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text('Rider instructions: ${profile.note}',
                            style: const TextStyle(fontSize: 12, color: Color(0xFF9A5B00))),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      );

  Widget _paymentCard() => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Payment Method',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            for (var i = 0; i < _methodNames.length; i++) _paymentTile(i),
          ],
        ),
      );

  Widget _paymentTile(int i) {
    final selected = _payment == i;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => setState(() => _payment = i),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
            color: selected ? const Color(0xFFF1ECFA) : Colors.transparent,
            borderRadius: BorderRadius.circular(10)),
        child: Row(
          children: [
            Icon(_methodIcons[i], color: AppColors.green),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_methodNames[i], style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(_methodSubtitles[i],
                      style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                ],
              ),
            ),
            Icon(selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                color: selected ? AppColors.primary : AppColors.textMuted),
          ],
        ),
      ),
    );
  }

  // ---------- bill ----------
  Widget _billCard(CartService cart) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Bill Summary',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            _billRow('Items Subtotal', formatRs(cart.subtotal)),
            _billRow('Delivery Fee', formatRs(cart.deliveryFee)),
            _billRow('Platform Fee', formatRs(cart.platformFee)),
            const Divider(height: 24),
            Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text('Total Amount',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                    Text('Incl. all local taxes',
                        style: TextStyle(fontSize: 11, color: AppColors.green)),
                  ],
                ),
                const Spacer(),
                Text(formatRs(cart.total),
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary)),
              ],
            ),
          ],
        ),
      );

  Widget _billRow(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            Text(label, style: const TextStyle(color: AppColors.textMuted)),
            const Spacer(),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
          ],
        ),
      );

  Widget _guaranteeBanner() => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: const Color(0xFFE3EEEA), borderRadius: BorderRadius.circular(12)),
        child: Row(
          children: const [
            Icon(Icons.bolt, color: AppColors.green),
            SizedBox(width: 10),
            Expanded(
              child: Text.rich(
                TextSpan(
                  style: TextStyle(fontSize: 12),
                  children: [
                    TextSpan(
                        text: 'Superfast Guarantee: ',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    TextSpan(
                        text: 'Delivered fresh & hot under 30 mins or get 100 bonus reward points!'),
                  ],
                ),
              ),
            ),
          ],
        ),
      );

  // ---------- place order ----------
  Widget _placeOrderBar(CartService cart) => Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        decoration: const BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(color: Color(0x14000000), blurRadius: 10, offset: Offset(0, -2))],
        ),
        child: ElevatedButton(
          onPressed: _placing ? null : () => _placeOrder(cart),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: _placing
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: const [
                        Icon(Icons.shopping_bag_outlined),
                        SizedBox(width: 8),
                        Text('Place Order',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      ],
                    ),
                    Row(
                      children: [
                        Text(formatRs(cart.total),
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                        const SizedBox(width: 4),
                        const Icon(Icons.arrow_forward, size: 18),
                      ],
                    ),
                  ],
                ),
        ),
      );

  Future<void> _placeOrder(CartService cart) async {
    setState(() => _placing = true);
    try {
      final profile = await _profileService.getProfile();
      final total = cart.total;
      final method = _methodNames[_payment];
      final tag = _methodTags[_payment];
      final code = await _orderService.placeOrder(
        restaurantId: cart.restaurantId ?? '',
        restaurantName: cart.restaurantName ?? 'QuickBite Partner',
        restaurantAddress: cart.restaurantArea ?? '',
        restaurantLat: cart.restaurantLat,
        restaurantLng: cart.restaurantLng,
        items: cart.items,
        subtotal: cart.subtotal,
        deliveryFee: cart.deliveryFee,
        platformFee: cart.platformFee,
        total: total,
        paymentMethod: method,
        paymentTag: tag,
        deliveryAddress: profile.address,
        deliveryLat: profile.lat,
        deliveryLng: profile.lng,
        deliveryNote: profile.note,
      );
      if (!mounted) return;
      cart.clear();
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Order placed 🎉'),
          content: Text('Order $code sent to kitchen!\nTotal ${formatRs(total)} • $method'),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Track Order'))],
        ),
      );
      if (!mounted) return;
      if (widget.onOrderPlaced != null) {
        widget.onOrderPlaced!();
      } else {
        widget.onBack();
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text('Could not place order: $e'),
          backgroundColor: Colors.red.shade700,
        ));
    } finally {
      if (mounted) setState(() => _placing = false);
    }
  }
}
