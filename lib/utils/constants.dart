import 'package:flutter/material.dart';

class AppColors {
  static const primary = Color(0xFFD70F64);
  static const background = Color(0xFFFAF7FF);
  static const chip = Color(0xFFEDEBEF);
  static const textMuted = Color(0xFF6B6B76);
  static const green = Color(0xFF0B8A4B);
  static const star = Color(0xFFF59E0B);
}

class AppStrings {
  static const appName = 'QuickBite';
  static const tagline = 'Lahore’s Fastest Food & Grocery Delivery';
  static const splashLoading = 'Setting up your table...';
  static const appVersion = 'v1.0.0';
  static const defaultEta = '25-30 min';
  static const welcomePromoCode = 'LAHORE40';
  static const branchName = 'Gulberg Branch (BOC-01)'; // TODO: from the restaurant's Firestore profile
  static const menuCategories = ['Burgers', 'Loaded Fries', 'Shakes & Drinks', 'Starters'];
  static const splashDelaySeconds = 3;
  static const searchHint = 'Search burgers, biryani, groceries...';
  static const categories = ['All', 'Fast Food', 'Biryani & Desi', 'Burgers', 'Chaat'];
  static const cuisines = [
    'Burgers & Fast Food',
    'Biryani & Desi',
    'Pizza & Italian',
    'BBQ & Karahi',
    'Bakery & Desserts',
    'Mart & Grocery',
  ];
}

class AppFees {
  static const delivery = 49;
  static const platform = 15;
}

class AppLimits {
  static const minPasswordLength = 6;
}

class AppMapDefaults {
  // Gulberg III, Lahore (default restaurant center)
  static const defaultLat = 31.5126;
  static const defaultLng = 74.3514;
  // DHA Phase 3, Lahore (default customer drop-off)
  static const defaultCustomerLat = 31.4720;
  static const defaultCustomerLng = 74.3792;
}