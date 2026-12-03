import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/restaurant_profile.dart';
import '../services/auth_service.dart';
import '../services/order_service.dart';
import '../services/restaurant_service.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';
import '../widgets/admin_widgets.dart';
import 'login_screen.dart';

class KitchenTerminalScreen extends StatefulWidget {
  const KitchenTerminalScreen({super.key});

  @override
  State<KitchenTerminalScreen> createState() => _KitchenTerminalScreenState();
}

class _KitchenTerminalScreenState extends State<KitchenTerminalScreen> {
  final _restaurants = RestaurantService();
  final _ordersService = OrderService();
  late Future<RestaurantProfile?> _restaurantFuture;
  Stream<List<LiveOrder>>? _ordersStream;
  String? _ordersStreamFor;

  /// Same stream across rebuilds (tab switches) unless the restaurant changes.
  Stream<List<LiveOrder>> _ordersFor(String restaurantId) {
    if (_ordersStream == null || _ordersStreamFor != restaurantId) {
      _ordersStreamFor = restaurantId;
      _ordersStream = _ordersService.watchRestaurantOrders(restaurantId);
    }
    return _ordersStream!;
  }
  String _tab = 'placed'; // placed | preparing | ready
  bool _soundOn = true;

  @override
  void initState() {
    super.initState();
    _restaurantFuture = _restaurants.currentOwnerRestaurant();
  }

  void _msg(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  // ---------- actions ----------
  Future<void> _accept(LiveOrder o) async {
    try {
      final riderName = await _ordersService.acceptOrder(o);
      if (!mounted) return;
      _msg(riderName != null
          ? '${o.code} accepted • Rider $riderName assigned'
          : '${o.code} accepted • Searching for an available rider');
    } catch (e) {
      if (mounted) _msg('Could not accept order: $e');
    }
  }

  Future<void> _retryRider(LiveOrder o) async {
    try {
      final riderName = await _ordersService.retryAssignRider(o);
      if (!mounted) return;
      _msg(riderName != null
          ? 'Assigned rider $riderName to ${o.code}'
          : 'All riders are currently busy. Try again in a moment.');
    } catch (e) {
      if (mounted) _msg('Could not assign rider: $e');
    }
  }

  Future<void> _reject(LiveOrder o) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Reject ${o.code}?'),
        content: const Text('The customer will be notified that this order was declined.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Reject')),
        ],
      ),
    );
    if (ok == true) {
      try {
        await _ordersService.rejectOrder(o);
        if (mounted) _msg('${o.code} rejected');
      } catch (e) {
        if (mounted) _msg('Could not reject order: $e');
      }
    }
  }

  Future<void> _markReady(LiveOrder o) async {
    try {
      await _ordersService.markReady(o);
      if (mounted) _msg('${o.code} is ready for pickup');
    } catch (e) {
      if (mounted) _msg('Could not update order: $e');
    }
  }

  Future<void> _handover(LiveOrder o) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => _PinDialog(expected: o.pin ?? ''),
    );
    if (ok == true) {
      try {
        await _ordersService.handoverToRider(o);
        if (mounted) _msg('${o.code} handed over to ${o.riderName ?? 'the rider'}');
      } catch (e) {
        if (mounted) _msg('Could not hand over order: $e');
      }
    }
  }

  Future<void> _confirmLogout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will stop receiving new orders on this device.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Log Out')),
        ],
      ),
    );
    if (ok == true) {
      if (!mounted) return;
      await AuthService().signOut();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  // ---------- build ----------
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
          return Scaffold(
            backgroundColor: AppColors.background,
            appBar: AppBar(
              title: const Text('Kitchen Terminal'),
              actions: [IconButton(onPressed: _confirmLogout, icon: const Icon(Icons.logout))],
            ),
            body: const Center(
              child: EmptyState(
                icon: Icons.storefront_outlined,
                title: 'No restaurant linked',
                subtitle: 'Ask the Admin to link this account to a restaurant.',
              ),
            ),
          );
        }

        return StreamBuilder<List<LiveOrder>>(
          stream: _ordersFor(restaurant.id),
          builder: (context, snap) {
            final all = snap.data ?? const <LiveOrder>[];
            final visible = all.where((o) => o.status == _tab).toList();
            return Scaffold(
              backgroundColor: AppColors.background,
              body: SafeArea(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _header(restaurant),
                    const SizedBox(height: 12),
                    _stats(all),
                    const SizedBox(height: 12),
                    _tabs(all),
                    const SizedBox(height: 16),
                    if (snap.hasError)
                      StreamErrorBox(snap.error!)
                    else if (!snap.hasData)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 48),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (visible.isEmpty)
                      _empty()
                    else
                      ...visible.map(_card),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _header(RestaurantProfile r) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Row(
          children: [
            const Icon(Icons.circle, size: 12, color: AppColors.green),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('Kitchen Terminal',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      const SizedBox(width: 8),
                      _tag('LIVE', const Color(0xFFD7F5E1), AppColors.green),
                    ],
                  ),
                  Text('Accepting orders • ${r.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                ],
              ),
            ),
            _iconBtn(_soundOn ? Icons.volume_up_outlined : Icons.volume_off_outlined, () {
              setState(() => _soundOn = !_soundOn);
            }),
            const SizedBox(width: 6),
            _iconBtn(Icons.logout, _confirmLogout),
          ],
        ),
      );

  Widget _iconBtn(IconData icon, VoidCallback onTap) => InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
              color: const Color(0xFFF1ECFA), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, size: 18, color: AppColors.textMuted),
        ),
      );

  Widget _stats(List<LiveOrder> all) {
    final active = all.where((o) => o.isActive).length;
    final completed = all.where((o) => o.status == 'delivered').length;
    final revenue = all
        .where((o) => o.status != 'rejected')
        .fold<int>(0, (s, o) => s + o.subtotal);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          _stat(
            'Active',
            Text.rich(TextSpan(children: [
              TextSpan(
                  text: '$active',
                  style: const TextStyle(
                      fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.primary)),
              const TextSpan(
                  text: ' tickets',
                  style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
            ])),
          ),
          _divider(),
          _stat(
            'Completed',
            Text('$completed', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          ),
          _divider(),
          _stat(
            'Revenue',
            Text.rich(TextSpan(children: [
              const TextSpan(
                  text: 'Rs. ',
                  style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
              TextSpan(
                  text: revenue >= 1000
                      ? '${(revenue / 1000).toStringAsFixed(1)}k'
                      : '$revenue',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            ])),
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, Widget value) => Expanded(
        child: Column(
          children: [
            Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
            const SizedBox(height: 2),
            value,
          ],
        ),
      );

  Widget _divider() => Container(width: 1, height: 40, color: AppColors.chip);

  Widget _tabs(List<LiveOrder> all) => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
            color: const Color(0xFFEDEBEF), borderRadius: BorderRadius.circular(14)),
        child: Row(
          children: [
            _tabButton('Pending', 'placed', all),
            _tabButton('Preparing', 'preparing', all),
            _tabButton('Ready', 'ready', all),
          ],
        ),
      );

  Widget _tabButton(String label, String status, List<LiveOrder> all) {
    final selected = _tab == status;
    final count = all.where((o) => o.status == status).length;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tab = status),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(label,
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: selected ? AppColors.primary : AppColors.textMuted)),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                    color: selected ? AppColors.primary : AppColors.chip,
                    borderRadius: BorderRadius.circular(10)),
                child: Text('$count',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: selected ? Colors.white : AppColors.textMuted)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _empty() => const Padding(
        padding: EdgeInsets.symmetric(vertical: 64),
        child: Column(
          children: [
            Icon(Icons.soup_kitchen_outlined, size: 64, color: AppColors.textMuted),
            SizedBox(height: 12),
            Text('No orders here', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            SizedBox(height: 4),
            Text('New tickets will appear automatically',
                style: TextStyle(color: AppColors.textMuted)),
          ],
        ),
      );

  // ---------- cards ----------
  Widget _card(LiveOrder o) {
    switch (o.status) {
      case 'placed':
        return _pendingCard(o);
      case 'preparing':
        return _preparingCard(o);
      default:
        return _readyCard(o);
    }
  }

  Widget _shell(List<Widget> children) => Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
      );

  Widget _titleRow(LiveOrder o, Widget tag) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(o.code, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                tag,
              ],
            ),
          ),
          const SizedBox(width: 8),
          _paymentPill(o),
        ],
      );

  Widget _pendingCard(LiveOrder o) => _shell([
        _titleRow(o, _tag('NEW', const Color(0xFFFFE2C7), const Color(0xFF9A5B00))),
        const SizedBox(height: 4),
        _customerLine(o.customerName,
            time: o.createdAt != null ? formatDateTime(o.createdAt!) : 'Just now'),
        const SizedBox(height: 12),
        _itemsBox(o, showTotals: true),
        if (o.deliveryNote != null && o.deliveryNote!.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: const Color(0xFFFFE9DC), borderRadius: BorderRadius.circular(12)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.sticky_note_2_outlined, size: 18, color: Color(0xFF9A5B00)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('Customer Note: "${o.deliveryNote}"',
                      style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF5A3300))),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
              color: const Color(0xFFF3EEFA), borderRadius: BorderRadius.circular(10)),
          child: Row(
            children: const [
              Icon(Icons.two_wheeler, size: 16, color: AppColors.primary),
              SizedBox(width: 8),
              Expanded(
                child: Text('A random available rider will be assigned when you accept.',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              flex: 2,
              child: SizedBox(
                height: 50,
                child: OutlinedButton.icon(
                  onPressed: () => _reject(o),
                  icon: const Icon(Icons.cancel_outlined, size: 18),
                  label: const Text('Reject'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.chip),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 3,
              child: SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: () => _accept(o),
                  icon: const Icon(Icons.check, size: 18),
                  label: Text('Accept (${o.prepMinutes}m)'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ]);

  Widget _preparingCard(LiveOrder o) => _shell([
        _titleRow(o, _tag('PREPARING', const Color(0xFFFFE2C7), const Color(0xFF9A5B00))),
        const SizedBox(height: 4),
        _customerLine(o.customerName,
            time: o.createdAt != null ? formatDateTime(o.createdAt!) : 'Just now'),
        const SizedBox(height: 12),
        _itemsBox(o, showTotals: false),
        const SizedBox(height: 12),
        _riderStrip(o),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton.icon(
            onPressed: () => _markReady(o),
            icon: const Icon(Icons.room_service_outlined),
            label: const Text('Mark as Ready for Pickup',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0B6B3A),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
      ]);

  Widget _readyCard(LiveOrder o) {
    final summary = o.items.map((l) => '${l.quantity}x ${l.name}').join(', ');
    final initials = (o.riderName ?? 'R')
        .split(' ')
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();
    return _shell([
      _titleRow(o, _tag('READY ON COUNTER', const Color(0xFF7CF5A3), const Color(0xFF0B5A30))),
      const SizedBox(height: 4),
      Row(
        children: [
          Text(o.customerName, style: const TextStyle(fontWeight: FontWeight.w700)),
          const Text('  •  Packed & Sealed',
              style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
        ],
      ),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: const Color(0xFFF3EEFA), borderRadius: BorderRadius.circular(10)),
        child: Row(
          children: [
            Expanded(
              child: Text(summary,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13)),
            ),
            const SizedBox(width: 8),
            Text('${o.itemCount} Items', style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: const Color(0xFFFFEFEF), borderRadius: BorderRadius.circular(12)),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: AppColors.primary,
              child: Text(initials,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    o.riderName != null ? '${o.riderName} (Rider)' : 'No rider assigned yet',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(o.riderStatus,
                      style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                ],
              ),
            ),
            // The PIN is deliberately not shown here: the customer shares it with
            // their rider, and the rider must quote it to collect the order.
            const Icon(Icons.lock_outline, color: AppColors.textMuted),
          ],
        ),
      ),
      if (o.riderId == null) ...[
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () => _retryRider(o),
          icon: const Icon(Icons.refresh, size: 16),
          label: const Text('Retry Assign Rider'),
        ),
      ],
      const SizedBox(height: 14),
      SizedBox(
        width: double.infinity,
        height: 52,
        child: ElevatedButton.icon(
          // No rider means nobody holds the PIN yet, so handover must wait.
          onPressed: o.riderId == null ? null : () => _handover(o),
          icon: const Icon(Icons.qr_code_scanner),
          label: const Text('Handover to Rider (Verify PIN)',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF2B2B33),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ),
    ]);
  }

  // ---------- small pieces ----------
  Widget _tag(String text, Color bg, Color fg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
        child: Text(text,
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: fg)),
      );

  Widget _paymentPill(LiveOrder o) {
    final isCod = o.paymentTag == 'COD';
    final bg = isCod ? const Color(0xFFFFE2C7) : const Color(0xFFE3F6EA);
    final fg = isCod ? const Color(0xFF9A5B00) : AppColors.green;
    final icon = isCod ? Icons.payments_outlined : Icons.check_circle_outline;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 4),
          Text(isCod ? 'COD (${formatRs(o.total)})' : '${o.paymentTag} Paid',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg)),
        ],
      ),
    );
  }

  Widget _customerLine(String name, {required String time}) => Row(
        children: [
          Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
          const Text('  •  ', style: TextStyle(color: AppColors.textMuted)),
          const Icon(Icons.schedule, size: 13, color: AppColors.textMuted),
          const SizedBox(width: 3),
          Text(time, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
        ],
      );

  Widget _itemsBox(LiveOrder o, {required bool showTotals}) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: const Color(0xFFF3EEFA), borderRadius: BorderRadius.circular(12)),
        child: Column(
          children: [
            for (final line in o.items)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                      decoration: BoxDecoration(
                          color: const Color(0xFFE9E1F5), borderRadius: BorderRadius.circular(6)),
                      child: Text('${line.quantity}x',
                          style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(line.name,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
                    ),
                    Text(formatRs(line.lineTotal),
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            if (showTotals) ...[
              const Divider(height: 14),
              Row(
                children: [
                  const Text('ORDER TOTAL',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textMuted)),
                  const Spacer(),
                  const Text('Total: ',
                      style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                  Text(formatRs(o.total),
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                ],
              ),
            ],
          ],
        ),
      );

  Widget _riderStrip(LiveOrder o) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: o.riderName != null ? const Color(0xFFE3EEEA) : const Color(0xFFFFEFEF),
            borderRadius: BorderRadius.circular(12)),
        child: Row(
          children: [
            Icon(Icons.two_wheeler,
                color: o.riderName != null ? AppColors.green : AppColors.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    o.riderName != null ? '${o.riderName} (Rider)' : 'Searching for rider',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: o.riderName != null ? const Color(0xFF0B5A30) : AppColors.primary),
                  ),
                  Text(o.riderStatus,
                      style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                ],
              ),
            ),
            if (o.riderId == null)
              TextButton(
                onPressed: () => _retryRider(o),
                child: const Text('Assign'),
              ),
          ],
        ),
      );
}

/// Asks for the rider's 4-digit PIN and checks it.
class _PinDialog extends StatefulWidget {
  final String expected;
  const _PinDialog({required this.expected});

  @override
  State<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends State<_PinDialog> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _verify() {
    if (_controller.text == widget.expected) {
      Navigator.pop(context, true);
    } else {
      setState(() => _error = 'Incorrect PIN. Ask the rider for the customer\'s PIN.');
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Verify handover PIN'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Ask the rider for the 4-digit pickup PIN the customer gave them.'),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              autofocus: true,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              maxLength: 4,
              style: const TextStyle(fontSize: 24, letterSpacing: 8),
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onSubmitted: (_) => _verify(),
              decoration: InputDecoration(
                counterText: '',
                errorText: _error,
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: _verify, child: const Text('Verify')),
        ],
      );
}
