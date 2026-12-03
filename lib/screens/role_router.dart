import 'package:flutter/material.dart';
import '../models/user_role.dart';
import 'admin_shell.dart';
import 'main_shell.dart';
import 'restaurant_shell.dart';

/// Which home screen each type of user lands on after logging in.
Widget homeForRole(UserRole role) {
  switch (role) {
    case UserRole.customer:
      return const MainShell();
    case UserRole.restaurant:
      return const RestaurantShell();
    case UserRole.admin:
      return const AdminShell();
  }
}
