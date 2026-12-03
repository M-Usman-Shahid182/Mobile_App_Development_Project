import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../models/order_summary.dart';
import '../models/restaurant_profile.dart';
import '../models/rider_profile.dart';
import '../services/admin_service.dart';
import '../services/auth_service.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';
import '../widgets/admin_widgets.dart';
import 'add_restaurant_screen.dart';
import 'login_screen.dart';

class AdminOverviewScreen extends StatefulWidget {
  const AdminOverviewScreen({super.key});

  @override
  State<AdminOverviewScreen> createState() => _AdminOverviewScreenState();
}

class _AdminOverviewScreenState extends State<AdminOverviewScreen> {
  final _admin = AdminService();
  // Streams are created once; creating them in build() re-subscribes on every rebuild.
  late final _restaurantsStream = _admin.watchRestaurants();
  late final _ridersStream = _admin.watchRiders();
  late final _ordersStatStream = _admin.watchOrders();
  late final _ordersChartStream = _admin.watchOrders();
  late final _ordersStatusStream = _admin.watchOrders();
  late Future<int> _customers;

  @override
  void initState() {
    super.initState();
    _customers = _admin.countCustomers();
  }

  Future<void> _refresh() async {
    final f = _admin.countCustomers();
    setState(() => _customers = f);
    try {
      await f;
    } catch (_) {}
  }

  Future<void> _confirmLogout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will need to sign in again.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Log Out')),
        ],
      ),
    );
    if (ok == true) {
      await AuthService().signOut();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              _header(),
              const SizedBox(height: 16),
              _banner(),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _restaurantsStat()),
                  const SizedBox(width: 12),
                  Expanded(child: _customersStat()),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _ridersStat()),
                  const SizedBox(width: 12),
                  Expanded(child: _ordersStat()),
                ],
              ),
              const SizedBox(height: 16),
              _revenueChartCard(),
              const SizedBox(height: 16),
              _statusCard(),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AddRestaurantScreen()),
                  ),
                  icon: const Icon(Icons.add_business_outlined),
                  label: const Text('Add Restaurant',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() => Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
                color: AppColors.primary, borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.admin_panel_settings, color: Colors.white),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text('Admin Console',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              Text('QuickBite • Lahore',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
            ],
          ),
          const Spacer(),
          IconButton(onPressed: _confirmLogout, icon: const Icon(Icons.logout)),
        ],
      );

  Widget _banner() => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFFD70F64), Color(0xFF8E0B4B)]),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: const [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('MONITORING EVERYTHING',
                      style: TextStyle(color: Colors.white70, fontSize: 11)),
                  SizedBox(height: 4),
                  Text('Welcome back, Admin',
                      style: TextStyle(
                          color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800)),
                  SizedBox(height: 4),
                  Text('Restaurants, riders and orders update live.',
                      style: TextStyle(color: Colors.white, fontSize: 12)),
                ],
              ),
            ),
            CircleAvatar(
              radius: 26,
              backgroundColor: Color(0x33FFFFFF),
              child: Icon(Icons.insights, color: Colors.white),
            ),
          ],
        ),
      );

  // ---------- stat cards ----------
  Widget _statCard({
    required IconData icon,
    required Color color,
    required String label,
    required String value,
    String sub = '',
  }) =>
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: color.withValues(alpha: 0.12),
              child: Icon(icon, size: 19, color: color),
            ),
            const SizedBox(height: 10),
            Text(value, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
            Text(label,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            Text(sub.isEmpty ? ' ' : sub,
                style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
          ],
        ),
      );

  Widget _restaurantsStat() => StreamBuilder<List<RestaurantProfile>>(
        stream: _restaurantsStream,
        builder: (context, snap) {
          final list = snap.data;
          return _statCard(
            icon: Icons.storefront_outlined,
            color: AppColors.primary,
            label: 'Restaurants',
            value: snap.hasError ? '—' : (list == null ? '…' : '${list.where((r) => r.isActive).length}'),
            sub: list == null ? '' : 'active of ${list.length}',
          );
        },
      );

  Widget _customersStat() => FutureBuilder<int>(
        future: _customers,
        builder: (context, snap) => _statCard(
          icon: Icons.people_outline,
          color: const Color(0xFF5B3FCB),
          label: 'Customers',
          value: snap.hasError ? '—' : (snap.hasData ? '${snap.data}' : '…'),
          sub: 'registered',
        ),
      );

  Widget _ridersStat() => StreamBuilder<List<RiderProfile>>(
        stream: _ridersStream,
        builder: (context, snap) {
          final list = snap.data;
          return _statCard(
            icon: Icons.two_wheeler,
            color: AppColors.green,
            label: 'Riders free',
            value: snap.hasError ? '—' : (list == null ? '…' : '${list.where((r) => r.available).length}'),
            sub: list == null ? '' : 'of ${list.length} riders',
          );
        },
      );

  Widget _ordersStat() => StreamBuilder<List<OrderSummary>>(
        stream: _ordersStatStream,
        builder: (context, snap) {
          final list = snap.data;
          return _statCard(
            icon: Icons.receipt_long_outlined,
            color: const Color(0xFFE07B00),
            label: 'Orders',
            value: snap.hasError ? '—' : (list == null ? '…' : '${list.length}'),
            sub: list == null ? '' : '${list.where((o) => o.status == 'delivered').length} delivered',
          );
        },
      );

  // ---------- revenue & orders chart (fl_chart) ----------
  Widget _revenueChartCard() => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: StreamBuilder<List<OrderSummary>>(
          stream: _ordersChartStream,
          builder: (context, snap) {
            if (snap.hasError) return StreamErrorBox(snap.error!);
            final orders = snap.data;
            if (orders == null) {
              return const SizedBox(
                height: 160,
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final totalRev = orders
                .where((o) => o.status != 'rejected')
                .fold<int>(0, (s, o) => s + o.total);
            final counts = [
              for (final s in orderStatuses)
                orders.where((o) => o.status == s).length.toDouble(),
            ];
            final maxY = counts.fold<double>(4, (m, v) => v > m ? v : m) + 1;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text('Revenue & Order Analytics',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    const Spacer(),
                    Text(formatRs(totalRev),
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary)),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 160,
                  child: BarChart(
                    BarChartData(
                      maxY: maxY,
                      gridData: const FlGridData(show: false),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 24,
                            interval: maxY > 5 ? (maxY / 3).ceilToDouble() : 1,
                            getTitlesWidget: (v, _) => Text(
                              '${v.toInt()}',
                              style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (v, _) {
                              final idx = v.toInt();
                              if (idx < 0 || idx >= orderStatuses.length) {
                                return const SizedBox.shrink();
                              }
                              const shortLabels = [
                                'New',
                                'Prep',
                                'Ready',
                                'Way',
                                'Done',
                                'Rej',
                              ];
                              return Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  shortLabels[idx],
                                  style: const TextStyle(
                                      fontSize: 10, fontWeight: FontWeight.w600),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      barGroups: [
                        for (var i = 0; i < orderStatuses.length; i++)
                          BarChartGroupData(
                            x: i,
                            barRods: [
                              BarChartRodData(
                                toY: counts[i],
                                width: 18,
                                borderRadius:
                                    const BorderRadius.vertical(top: Radius.circular(6)),
                                color: statusColors(orderStatuses[i]).fg,
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      );

  // ---------- orders by status ----------
  Widget _statusCard() => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: StreamBuilder<List<OrderSummary>>(
          stream: _ordersStatusStream,
          builder: (context, snap) {
            if (snap.hasError) return StreamErrorBox(snap.error!);
            final orders = snap.data;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Orders by status',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                if (orders == null)
                  const Center(child: CircularProgressIndicator())
                else if (orders.isEmpty)
                  const Text('No orders yet. They will appear here as customers place them.',
                      style: TextStyle(color: AppColors.textMuted))
                else
                  for (final status in orderStatuses) _statusBar(status, orders),
              ],
            );
          },
        ),
      );

  Widget _statusBar(String status, List<OrderSummary> orders) {
    final count = orders.where((o) => o.status == status).length;
    final fraction = orders.isEmpty ? 0.0 : count / orders.length;
    final colors = statusColors(status);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        children: [
          Row(
            children: [
              Text(statusLabel(status), style: const TextStyle(fontWeight: FontWeight.w600)),
              const Spacer(),
              Text('$count', style: const TextStyle(fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 7,
              color: colors.fg,
              backgroundColor: AppColors.chip,
            ),
          ),
        ],
      ),
    );
  }
}
