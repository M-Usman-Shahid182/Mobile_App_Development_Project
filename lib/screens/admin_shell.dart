import 'package:flutter/material.dart';
import '../utils/constants.dart';
import 'admin_orders_screen.dart';
import 'admin_overview_screen.dart';
import 'admin_restaurants_screen.dart';
import 'admin_riders_screen.dart';

/// Home for the admin: Overview, Restaurants, Riders and Orders.
class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: const [
          AdminOverviewScreen(),
          AdminRestaurantsScreen(),
          AdminRidersScreen(),
          AdminOrdersScreen(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textMuted,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard_outlined), label: 'Overview'),
          BottomNavigationBarItem(icon: Icon(Icons.storefront_outlined), label: 'Restaurants'),
          BottomNavigationBarItem(icon: Icon(Icons.two_wheeler), label: 'Riders'),
          BottomNavigationBarItem(icon: Icon(Icons.receipt_long_outlined), label: 'Orders'),
        ],
      ),
    );
  }
}
