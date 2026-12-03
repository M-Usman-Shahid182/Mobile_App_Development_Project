import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/food_item.dart';
import '../services/cart_service.dart';
import '../utils/constants.dart';

/// Adds [food] to the cart, prompting to clear if the cart holds items from another restaurant.
Future<void> addFoodToCart(BuildContext context, FoodItem food) async {
  final cart = context.read<CartService>();
  if (cart.add(food)) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('${food.name} added to cart')));
    return;
  }

  final replace = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Start a new cart?'),
      content: Text(
        'Your cart already has items from ${cart.restaurantName}. '
        'Replace them with ${food.name} from ${food.restaurant}?',
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep')),
        ElevatedButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
          child: const Text('Replace'),
        ),
      ],
    ),
  );
  if (replace == true && context.mounted) {
    cart.replaceWith(food);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('${food.name} added to cart')));
  }
}
