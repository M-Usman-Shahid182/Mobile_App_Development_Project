import 'package:flutter/foundation.dart';
import '../models/cart_item.dart';
import '../models/food_item.dart';
import '../utils/constants.dart';

/// Holds the cart in memory and tells the UI whenever it changes.
class CartService extends ChangeNotifier {
  final List<CartItem> _items = [];

  List<CartItem> get items => List.unmodifiable(_items);
  bool get isEmpty => _items.isEmpty;
  int get itemCount => _items.fold(0, (sum, c) => sum + c.quantity);

  String? get restaurantId => _items.isEmpty ? null : _items.first.food.restaurantId;
  String? get restaurantName => _items.isEmpty ? null : _items.first.food.restaurant;
  String? get restaurantArea => _items.isEmpty ? null : _items.first.food.area;
  double? get restaurantLat => _items.isEmpty ? null : _items.first.food.restaurantLat;
  double? get restaurantLng => _items.isEmpty ? null : _items.first.food.restaurantLng;

  int get subtotal => _items.fold(0, (sum, c) => sum + c.total);
  int get deliveryFee => _items.isEmpty ? 0 : AppFees.delivery;
  int get platformFee => _items.isEmpty ? 0 : AppFees.platform;
  int get total => subtotal + deliveryFee + platformFee;

  /// Returns false if the item is from a different restaurant than the
  /// one already in the cart (the UI then asks the user what to do).
  bool add(FoodItem food) {
    if (_items.isNotEmpty) {
      final first = _items.first.food;
      final sameRestaurant = (first.restaurantId.isNotEmpty && food.restaurantId.isNotEmpty)
          ? first.restaurantId == food.restaurantId
          : first.restaurant == food.restaurant;
      if (!sameRestaurant) return false;
    }
    final i = _items.indexWhere((c) =>
        (c.food.id.isNotEmpty && food.id.isNotEmpty)
            ? c.food.id == food.id
            : c.food.name == food.name);
    if (i >= 0) {
      _items[i].quantity++;
    } else {
      _items.add(CartItem(food: food));
    }
    notifyListeners();
    return true;
  }

  void replaceWith(FoodItem food) {
    _items
      ..clear()
      ..add(CartItem(food: food));
    notifyListeners();
  }

  void increase(CartItem item) {
    item.quantity++;
    notifyListeners();
  }

  void decrease(CartItem item) {
    if (item.quantity > 1) {
      item.quantity--;
    } else {
      _items.remove(item);
    }
    notifyListeners();
  }

  void remove(CartItem item) {
    _items.remove(item);
    notifyListeners();
  }

  void clear() {
    _items.clear();
    notifyListeners();
  }
}
