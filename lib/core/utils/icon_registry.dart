import 'package:flutter/material.dart';

class IconRegistry {
  IconRegistry._();

  static const Map<String, IconData> icons = {
    'restaurant': Icons.restaurant_rounded,
    'directions_car': Icons.directions_car_rounded,
    'shopping_bag': Icons.shopping_bag_rounded,
    'home': Icons.home_rounded,
    'receipt_long': Icons.receipt_long_rounded,
    'movie': Icons.movie_rounded,
    'medical_services': Icons.medical_services_rounded,
    'school': Icons.school_rounded,
    'flight': Icons.flight_rounded,
    'category': Icons.category_rounded,
    'payments': Icons.payments_rounded,
    'storefront': Icons.storefront_rounded,
    'work': Icons.work_rounded,
    'trending_up': Icons.trending_up_rounded,
    'card_giftcard': Icons.card_giftcard_rounded,
    'account_balance_wallet': Icons.account_balance_wallet_rounded,
    'local_cafe': Icons.local_cafe_rounded,
    'local_grocery_store': Icons.local_grocery_store_rounded,
    'local_gas_station': Icons.local_gas_station_rounded,
    'phone_android': Icons.phone_android_rounded,
    'wifi': Icons.wifi_rounded,
    'bolt': Icons.bolt_rounded,
    'fitness_center': Icons.fitness_center_rounded,
    'pets': Icons.pets_rounded,
    'savings': Icons.savings_rounded,
    'volunteer_activism': Icons.volunteer_activism_rounded,
    'build': Icons.build_rounded,
    'child_care': Icons.child_care_rounded,
  };

  static const List<int> colorPalette = [
    0xFF2E6F5E,
    0xFF18794E,
    0xFF00897B,
    0xFF2980B9,
    0xFF1E88E5,
    0xFF5E35B1,
    0xFF8E44AD,
    0xFFE67E22,
    0xFFF59E0B,
    0xFFD35400,
    0xFFEF4444,
    0xFFEC4899,
    0xFF34495E,
    0xFF607D8B,
  ];

  static IconData resolve(String key) => icons[key] ?? Icons.category_rounded;
}
