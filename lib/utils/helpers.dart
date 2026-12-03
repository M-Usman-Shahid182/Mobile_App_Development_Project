import 'package:flutter/material.dart';
import 'constants.dart';

/// Formats 1994 -> "Rs. 1,994".
String formatRs(int amount) {
  final digits = amount
      .toString()
      .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');
  return 'Rs. $digits';
}

/// Formats a DateTime as "3 Dec, 8:08 PM".
String formatDateTime(DateTime dt) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
  final min = dt.minute.toString().padLeft(2, '0');
  final ampm = dt.hour >= 12 ? 'PM' : 'AM';
  return '${dt.day} ${months[dt.month - 1]}, $hour12:$min $ampm';
}

/// Background and foreground badge colors for an order status string.
({Color bg, Color fg}) statusColors(String status) {
  switch (status) {
    case 'placed':
      return (bg: const Color(0xFFFFE2C7), fg: const Color(0xFF9A5B00));
    case 'preparing':
      return (bg: const Color(0xFFFFE9DC), fg: const Color(0xFFE07B00));
    case 'ready':
      return (bg: const Color(0xFFD7F5E1), fg: AppColors.green);
    case 'on_the_way':
      return (bg: const Color(0xFFFCE4EE), fg: AppColors.primary);
    case 'delivered':
      return (bg: const Color(0xFFE3F6EA), fg: AppColors.green);
    case 'rejected':
      return (bg: const Color(0xFFFFE5E5), fg: const Color(0xFFB71C1C));
    default:
      return (bg: AppColors.chip, fg: AppColors.textMuted);
  }
}
