import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quickbite/models/food_item.dart';
import 'package:quickbite/services/cart_service.dart';
import 'package:quickbite/utils/helpers.dart';
import 'package:quickbite/utils/validators.dart';
import 'package:quickbite/widgets/food_card.dart';

void main() {
  test('CartService enforces single-restaurant cart and totals', () {
    final cart = CartService();
    const burger = FoodItem(
      id: '1',
      restaurantId: 'r1',
      name: 'Smash Burger',
      restaurant: 'Burger Lab',
      area: 'Gulberg',
      description: 'Beef smash',
      price: 750,
      rating: 4.8,
      time: '20m',
      categories: ['Burgers'],
      emoji: '🍔',
    );
    const biryani = FoodItem(
      id: '2',
      restaurantId: 'r2',
      name: 'Chicken Biryani',
      restaurant: 'Master Biryani',
      area: 'DHA',
      description: 'Spicy rice',
      price: 420,
      rating: 4.9,
      time: '25m',
      categories: ['Biryani & Desi'],
      emoji: '🍛',
    );

    expect(cart.add(burger), isTrue);
    expect(cart.add(biryani), isFalse);
    expect(cart.itemCount, 1);
    expect(cart.subtotal, 750);

    cart.replaceWith(biryani);
    expect(cart.restaurantName, 'Master Biryani');
    expect(cart.subtotal, 420);
  });

  test('Validators and helpers work for coordinates and currency', () {
    expect(formatRs(1994), 'Rs. 1,994');
    expect(Validators.coordinate('31.5204', min: -90, max: 90, label: 'latitude'), isNull);
    expect(Validators.coordinate('200', min: -90, max: 90, label: 'latitude'), isNotNull);
    expect(statusColors('delivered').fg, isNotNull);
  });

  testWidgets('FoodCard renders item details and add button', (WidgetTester tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FoodCard(
            item: sampleFoodItems.first,
            onAdd: () => tapped = true,
          ),
        ),
      ),
    );

    expect(find.text(sampleFoodItems.first.name), findsOneWidget);
    await tester.tap(find.byIcon(Icons.add));
    expect(tapped, isTrue);
  });
}
