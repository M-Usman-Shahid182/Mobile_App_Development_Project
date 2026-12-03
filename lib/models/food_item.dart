class FoodItem {
  final String id;
  final String restaurantId;
  final String name;
  final String restaurant;
  final String area;
  final String description;
  final int price;
  final double rating;
  final String time;
  final String? badge;
  final List<String> categories;
  final String emoji;
  final String? imageUrl;
  final double? restaurantLat;
  final double? restaurantLng;

  const FoodItem({
    this.id = '',
    this.restaurantId = '',
    required this.name,
    required this.restaurant,
    required this.area,
    required this.description,
    required this.price,
    required this.rating,
    required this.time,
    required this.categories,
    required this.emoji,
    this.badge,
    this.imageUrl,
    this.restaurantLat,
    this.restaurantLng,
  });
}

const sampleFoodItems = <FoodItem>[
  FoodItem(
    name: 'Gulberg Smash Burger',
    restaurant: 'Burger Lab',
    area: 'Gulberg, Lahore',
    description: 'Fast delivery in Gulberg & DHA',
    price: 750,
    rating: 4.8,
    time: '20m',
    badge: 'Popular',
    categories: ['Fast Food', 'Burgers'],
    emoji: '🍔',
  ),
  FoodItem(
    name: 'Special Chicken Biryani',
    restaurant: 'Butt Biryani',
    area: 'Lakshmi Chowk, Lahore',
    description: 'Spicy basmati & tender chicken',
    price: 420,
    rating: 4.9,
    time: '25m',
    badge: 'Top Rated',
    categories: ['Biryani & Desi'],
    emoji: '🍛',
  ),
  FoodItem(
    name: 'Crispy Zinger & Wings Combo',
    restaurant: 'Daily Deli Co.',
    area: 'MM Alam Rd, Lahore',
    description: '1 Zinger Burger + 2 Hot Wings',
    price: 890,
    rating: 4.7,
    time: '15-20m',
    categories: ['Fast Food', 'Burgers'],
    emoji: '🍗',
  ),
  FoodItem(
    name: 'Nutella Stuffed Naan',
    restaurant: 'Maro Tandoors',
    area: 'Model Town, Lahore',
    description: 'Fresh clay-oven baked • Sweet treat',
    price: 380,
    rating: 4.8,
    time: '30m',
    categories: ['Biryani & Desi'],
    emoji: '🫓',
  ),
  FoodItem(
    name: "Zack's Loaded Fries",
    restaurant: "Zack's",
    area: 'DHA Phase 5, Lahore',
    description: 'Cheesy, crispy & loaded',
    price: 450,
    rating: 4.6,
    time: '20m',
    categories: ['Fast Food'],
    emoji: '🍟',
  ),
];
