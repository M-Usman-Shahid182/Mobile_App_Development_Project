import 'package:flutter/material.dart';
import '../models/order_summary.dart';
import '../services/admin_service.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';
import '../widgets/admin_widgets.dart';

/// Every order from every restaurant, newest first, with a status filter.
class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({super.key});

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  final _admin = AdminService();
  // Streams are created once; creating them in build() re-subscribes on every rebuild.
  late final _ordersStream = _admin.watchOrders();
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: StreamBuilder<List<OrderSummary>>(
          stream: _ordersStream,
          builder: (context, snap) {
            final all = snap.data;
            final shown = all == null
                ? <OrderSummary>[]
                : (_filter == 'all' ? all : all.where((o) => o.status == _filter).toList());
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    const Text('Orders',
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                    const SizedBox(width: 8),
                    if (all != null)
                      StatusPill('${all.length}',
                          bg: const Color(0xFFFCE4EE), fg: AppColors.primary),
                  ],
                ),
                const SizedBox(height: 12),
                _chips(all ?? const []),
                const SizedBox(height: 12),
                if (snap.hasError)
                  StreamErrorBox(snap.error!)
                else if (all == null)
                  const Padding(
                    padding: EdgeInsets.only(top: 64),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (shown.isEmpty)
                  const EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'No orders here',
                    subtitle: 'Orders appear as customers place them.',
                  )
                else
                  ...shown.map(_card),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _chips(List<OrderSummary> all) {
    final keys = ['all', ...orderStatuses];
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: keys.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final k = keys[i];
          final count = k == 'all' ? all.length : all.where((o) => o.status == k).length;
          final selected = _filter == k;
          return ChoiceChip(
            label: Text('${k == 'all' ? 'All' : statusLabel(k)} ($count)'),
            selected: selected,
            showCheckmark: selected,
            checkmarkColor: Colors.white,
            selectedColor: AppColors.primary,
            backgroundColor: AppColors.chip,
            side: BorderSide.none,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            labelStyle: TextStyle(
                fontWeight: FontWeight.w600, color: selected ? Colors.white : Colors.black87),
            onSelected: (_) => setState(() => _filter = k),
          );
        },
      ),
    );
  }

  Widget _card(OrderSummary o) {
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
              Text(o.code, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(width: 8),
              StatusPill(statusLabel(o.status).toUpperCase(), bg: colors.bg, fg: colors.fg),
              const Spacer(),
              Text(formatRs(o.total),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 6),
          Text('${o.customerName}  →  ${o.restaurantName}',
              style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(
            [
              if (o.paymentMethod.isNotEmpty) o.paymentMethod,
              if (o.createdAt != null) formatDateTime(o.createdAt!),
            ].join(' • '),
            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
