import 'dart:async';
import 'package:flutter/material.dart';
import '../models/order_summary.dart';
import '../services/order_service.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';
import '../widgets/admin_widgets.dart';
import '../widgets/live_delivery_map.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  final _ordersService = OrderService();
  late final Stream<List<LiveOrder>> _ordersStream;
  int _tab = 0; // 0 = Active Orders, 1 = Order History
  Timer? _simTimer;

  /// Simulated ride time from pickup to drop-off.
  static const _rideDuration = Duration(minutes: 15);

  @override
  void initState() {
    super.initState();
    // Created once: re-creating it in build() would re-subscribe on every rebuild.
    _ordersStream = _ordersService.watchCustomerOrders();
  }

  @override
  void dispose() {
    _simTimer?.cancel();
    super.dispose();
  }

  /// Runs the map-animation ticker only while some order is on the way.
  void _syncSimTimer(List<LiveOrder> active) {
    final needed = active.any((o) => o.status == 'on_the_way');
    if (needed && _simTimer == null) {
      _simTimer = Timer.periodic(const Duration(seconds: 2), (_) {
        if (mounted) setState(() {});
      });
    } else if (!needed && _simTimer != null) {
      _simTimer!.cancel();
      _simTimer = null;
    }
  }

  /// How far (0.05–0.95) the rider is along the route, based on this order's pickup time.
  double _rideProgress(LiveOrder o) {
    final start = o.pickedUpAt;
    if (start == null) return 0.05;
    final elapsed = DateTime.now().difference(start).inSeconds;
    return (elapsed / _rideDuration.inSeconds).clamp(0.05, 0.95).toDouble();
  }

  Future<void> _markDelivered(LiveOrder o) async {
    try {
      await _ordersService.markDelivered(o);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('${o.code} marked as delivered!')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('Could not update order: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: StreamBuilder<List<LiveOrder>>(
          stream: _ordersStream,
          builder: (context, snap) {
            final all = snap.data ?? const <LiveOrder>[];
            final active = all.where((o) => o.isActive).toList();
            final history = all.where((o) => !o.isActive).toList();
            _syncSimTimer(active);

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _tabs(active.length),
                const SizedBox(height: 16),
                if (snap.hasError)
                  StreamErrorBox(snap.error!)
                else if (!snap.hasData)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_tab == 0)
                  ..._activeTab(active)
                else
                  ..._historyTab(history),
              ],
            );
          },
        ),
      ),
    );
  }

  // ---------- tabs ----------
  Widget _tabs(int activeCount) => Container(
        padding: const EdgeInsets.all(4),
        decoration:
            BoxDecoration(color: AppColors.chip, borderRadius: BorderRadius.circular(30)),
        child: Row(
          children: [
            _tabButton('Active Orders', 0, badge: activeCount),
            _tabButton('Order History', 1),
          ],
        ),
      );

  Widget _tabButton(String label, int index, {int badge = 0}) {
    final selected = _tab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tab = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
              color: selected ? AppColors.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(26)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(label,
                  style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: selected ? Colors.white : AppColors.textMuted)),
              if (badge > 0) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                      color: selected ? Colors.white24 : AppColors.chip,
                      borderRadius: BorderRadius.circular(10)),
                  child: Text('$badge',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: selected ? Colors.white : AppColors.textMuted)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ---------- active tab ----------
  List<Widget> _activeTab(List<LiveOrder> active) {
    if (active.isEmpty) {
      return [_emptyState('No active orders', 'Your current orders will appear here')];
    }
    return [
      for (final o in active) ...[
        _activeOrderCard(o),
        const SizedBox(height: 12),
        if (o.paymentTag == 'COD') _cashBanner(o),
        const SizedBox(height: 12),
      ],
    ];
  }

  double _progressForStatus(LiveOrder o) {
    switch (o.status) {
      case 'placed':
        return 0.2;
      case 'preparing':
        return 0.45;
      case 'ready':
        return 0.65;
      case 'on_the_way':
        return 0.75 + (_rideProgress(o) * 0.2);
      default:
        return 1.0;
    }
  }

  int _stepIndex(String status) {
    switch (status) {
      case 'placed':
        return 0;
      case 'preparing':
      case 'ready':
        return 1;
      case 'on_the_way':
        return 2;
      default:
        return 3;
    }
  }

  Widget _activeOrderCard(LiveOrder o) {
    final mapProgress = o.status == 'on_the_way' ? _rideProgress(o) : 0.0;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.circle, size: 10, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(statusLabel(o.status).toUpperCase(),
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary)),
              const Spacer(),
              Text(o.code,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textMuted)),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${o.prepMinutes}–${o.prepMinutes + 10} mins',
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              const Spacer(),
              Text(formatRs(o.total),
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.primary)),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: _progressForStatus(o),
              minHeight: 6,
              color: AppColors.primary,
              backgroundColor: AppColors.chip,
            ),
          ),
          const SizedBox(height: 14),
          LiveDeliveryMap(
            restaurantLat: o.restaurantLat ?? AppMapDefaults.defaultLat,
            restaurantLng: o.restaurantLng ?? AppMapDefaults.defaultLng,
            customerLat: o.deliveryLat ?? AppMapDefaults.defaultCustomerLat,
            customerLng: o.deliveryLng ?? AppMapDefaults.defaultCustomerLng,
            progress: mapProgress,
            riderLabel: o.riderName != null
                ? '${o.riderName} • ${o.riderStatus}'
                : o.riderStatus,
          ),
          const SizedBox(height: 14),
          _restaurantRow(o),
          const SizedBox(height: 16),
          _timeline(o),
          if (o.riderName != null) ...[
            const SizedBox(height: 4),
            _riderCard(o),
          ],
          if (o.riderName != null &&
              o.pin != null &&
              (o.status == 'preparing' || o.status == 'ready')) ...[
            const SizedBox(height: 10),
            _pinCard(o),
          ],
          if (o.status == 'on_the_way') ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: () => _markDelivered(o),
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('I Received My Order',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.green,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _restaurantRow(LiveOrder o) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: const Color(0xFFF3EEFA), borderRadius: BorderRadius.circular(12)),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: Colors.white, borderRadius: BorderRadius.circular(10)),
              child: Text(o.items.isNotEmpty ? o.items.first.emoji : '🍔',
                  style: const TextStyle(fontSize: 26)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(o.restaurantName,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                  Text('${o.itemCount} items • ${o.deliveryAddress}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                  color: const Color(0xFFFFE2C7), borderRadius: BorderRadius.circular(10)),
              child: Text(o.paymentTag,
                  style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF9A5B00))),
            ),
          ],
        ),
      );

  Widget _timeline(LiveOrder o) {
    final current = _stepIndex(o.status);
    final steps = <_Step>[
      const _Step('Order Placed', 'Waiting for restaurant confirmation'),
      _Step(
        o.status == 'ready' ? 'Ready for Pickup' : 'Kitchen Preparing',
        o.status == 'ready'
            ? 'Food packed • waiting for rider handover'
            : 'Chef is preparing your order',
      ),
      _Step(
        'Rider on the Way',
        o.riderName != null
            ? '${o.riderName} is heading to your drop-off'
            : 'Assigning an available rider',
        extra: o.riderVehicle == null ? null : 'Vehicle: ${o.riderVehicle} (${o.riderPlate ?? ''})',
      ),
      const _Step('Delivered', 'Tap "I Received My Order" upon arrival'),
    ];
    return Column(
      children: [
        for (var i = 0; i < steps.length; i++)
          _timelineRow(steps[i], i, current, isLast: i == steps.length - 1),
      ],
    );
  }

  Widget _timelineRow(_Step s, int i, int current, {required bool isLast}) {
    final done = i < current;
    final isCurrent = i == current;
    final lineColor = i + 1 < current
        ? AppColors.green
        : (i + 1 == current ? AppColors.primary : AppColors.chip);

    Widget dot;
    if (done) {
      dot = const CircleAvatar(
          radius: 14,
          backgroundColor: AppColors.green,
          child: Icon(Icons.check, size: 16, color: Colors.white));
    } else if (isCurrent) {
      dot = Container(
        width: 28,
        height: 28,
        decoration:
            const BoxDecoration(color: Color(0xFFFCD5E4), shape: BoxShape.circle),
        alignment: Alignment.center,
        child: const CircleAvatar(radius: 9, backgroundColor: AppColors.primary),
      );
    } else {
      dot = const CircleAvatar(
          radius: 14,
          backgroundColor: AppColors.chip,
          child: Icon(Icons.home_outlined, size: 15, color: AppColors.textMuted));
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                dot,
                if (!isLast) Expanded(child: Container(width: 2, color: lineColor)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.title,
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: i > current ? AppColors.textMuted : Colors.black87)),
                  const SizedBox(height: 2),
                  Text(s.subtitle,
                      style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                  if (s.extra != null && isCurrent)
                    Container(
                      margin: const EdgeInsets.only(top: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                          color: const Color(0xFFFCE4EE),
                          borderRadius: BorderRadius.circular(6)),
                      child: Text(s.extra!,
                          style: const TextStyle(fontSize: 11, color: AppColors.primary)),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _riderCard(LiveOrder o) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: const Color(0xFFF3EEFA), borderRadius: BorderRadius.circular(12)),
        child: Row(
          children: [
            const CircleAvatar(
              radius: 22,
              backgroundColor: Color(0xFFFCD5E4),
              child: Icon(Icons.person, color: AppColors.primary),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(o.riderName!,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.star, size: 14, color: AppColors.star),
                      Text('${o.riderRating ?? 4.8}',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    ],
                  ),
                  Text('${o.riderVehicle ?? 'Bike'} • ${o.riderPhone ?? ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                ],
              ),
            ),
          ],
        ),
      );

  /// The restaurant only releases the food to whoever quotes this PIN.
  Widget _pinCard(LiveOrder o) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: const Color(0xFFFCE4EE), borderRadius: BorderRadius.circular(12)),
        child: Row(
          children: [
            const Icon(Icons.lock_outline, color: AppColors.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Share this pickup PIN with ${o.riderName}. The restaurant hands over '
                'your food only after the rider quotes it.',
                style: const TextStyle(fontSize: 12),
              ),
            ),
            const SizedBox(width: 10),
            Text(o.pin!,
                style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2,
                    color: AppColors.primary)),
          ],
        ),
      );

  Widget _cashBanner(LiveOrder o) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(color: Color(0xFFFFE2C7), shape: BoxShape.circle),
              child: const Icon(Icons.payments_outlined, color: Color(0xFF9A5B00)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Keep ${formatRs(o.total)} ready',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  const Text('Exact change helps your rider complete delivery faster!',
                      style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                ],
              ),
            ),
          ],
        ),
      );

  // ---------- history tab ----------
  List<Widget> _historyTab(List<LiveOrder> history) {
    if (history.isEmpty) {
      return [_emptyState('No past orders', 'Delivered orders will show up here')];
    }
    return [for (final o in history) _historyCard(o)];
  }

  Widget _historyCard(LiveOrder o) {
    final colors = statusColors(o.status);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: AppColors.chip, borderRadius: BorderRadius.circular(10)),
                child: Text(o.items.isNotEmpty ? o.items.first.emoji : '🍔',
                    style: const TextStyle(fontSize: 26)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(o.restaurantName,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    Text(
                      '${o.createdAt != null ? formatDateTime(o.createdAt!) : ''} • ${o.itemCount} items',
                      style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
              StatusPill(statusLabel(o.status), bg: colors.bg, fg: colors.fg),
            ],
          ),
          const Divider(height: 24),
          Row(
            children: [
              Text(formatRs(o.total),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(width: 8),
              Text(o.code, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _emptyState(String title, String subtitle) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 64),
        child: Column(
          children: [
            const Icon(Icons.receipt_long_outlined, size: 64, color: AppColors.textMuted),
            const SizedBox(height: 12),
            Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(subtitle, style: const TextStyle(color: AppColors.textMuted)),
          ],
        ),
      );
}

class _Step {
  final String title;
  final String subtitle;
  final String? extra;
  const _Step(this.title, this.subtitle, {this.extra});
}
