import 'package:cloud_firestore/cloud_firestore.dart';

class MenuProduct {
  final String id;
  final String sku;
  final String name;
  final String category;
  final String description;
  final String prepTime;
  final int price;
  final int? promoPrice;
  final bool inStock;
  final bool halal;
  final bool bestseller;
  final String? imageUrl; // public URL of the photo in Supabase Storage

  const MenuProduct({
    this.id = '',
    required this.sku,
    required this.name,
    required this.category,
    required this.description,
    required this.price,
    this.prepTime = '15-20',
    this.promoPrice,
    this.inStock = true,
    this.halal = true,
    this.bestseller = false,
    this.imageUrl,
  });

  int get effectivePrice => promoPrice ?? price;
  String get emoji => emojiForCategory(category);

  factory MenuProduct.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return MenuProduct(
      id: doc.id,
      sku: (d['sku'] as String?) ?? doc.id,
      name: (d['name'] as String?) ?? '',
      category: (d['category'] as String?) ?? 'Burgers',
      description: (d['description'] as String?) ?? '',
      prepTime: (d['prepTime'] as String?) ?? '15-20',
      price: (d['price'] as num?)?.toInt() ?? 0,
      promoPrice: (d['promoPrice'] as num?)?.toInt(),
      inStock: (d['inStock'] as bool?) ?? true,
      halal: (d['halal'] as bool?) ?? true,
      bestseller: (d['bestseller'] as bool?) ?? false,
      imageUrl: d['imageUrl'] as String?,
    );
  }

  Map<String, dynamic> toMap() => {
        'sku': sku,
        'name': name,
        'category': category,
        'description': description,
        'prepTime': prepTime,
        'price': price,
        'promoPrice': promoPrice,
        'inStock': inStock,
        'halal': halal,
        'bestseller': bestseller,
        'imageUrl': imageUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      };

  MenuProduct copyWith({String? id, String? sku, bool? inStock}) => MenuProduct(
        id: id ?? this.id,
        sku: sku ?? this.sku,
        name: name,
        category: category,
        description: description,
        prepTime: prepTime,
        price: price,
        promoPrice: promoPrice,
        inStock: inStock ?? this.inStock,
        halal: halal,
        bestseller: bestseller,
        imageUrl: imageUrl,
      );
}

/// What the item form hands back to the menu screen.
class MenuFormResult {
  final MenuProduct? product;
  final bool deleted;
  const MenuFormResult.saved(this.product) : deleted = false;
  const MenuFormResult.deleted()
      : product = null,
        deleted = true;
}

String emojiForCategory(String category) {
  switch (category) {
    case 'Burgers':
      return '🍔';
    case 'Loaded Fries':
      return '🍟';
    case 'Shakes & Drinks':
      return '🥤';
    case 'Starters':
      return '🍗';
    case 'Pizza':
      return '🍕';
    case 'Biryani & Desi':
      return '🍛';
    case 'Chaat':
      return '🥗';
    default:
      return '🍽️';
  }
}

// Sample fallback data for previews/tests.
List<MenuProduct> buildSampleMenu() => const [
      MenuProduct(
        sku: 'BOC-01',
        name: 'The Firehouse Burger',
        category: 'Burgers',
        price: 890,
        description:
            'Smoked beef patty, spicy jalapeño relish, cheddar cheese, and signature BOC sauce.',
        halal: true,
      ),
      MenuProduct(
        sku: 'BOC-14',
        name: 'Messy BOC Fries',
        category: 'Loaded Fries',
        price: 550,
        description:
            'Crispy golden crinkle fries, hot molten cheddar, beef bacon bits & secret house sauce.',
      ),
      MenuProduct(
        sku: 'BOC-28',
        name: 'Lotus Biscoff Shake',
        category: 'Shakes & Drinks',
        price: 490,
        inStock: false,
        description:
            'Creamy dairy vanilla shake blended with authentic Belgian Lotus spread and crushed biscuits.',
      ),
      MenuProduct(
        sku: 'BOC-06',
        name: "Chick'n Crisp Deluxe",
        category: 'Burgers',
        price: 750,
        description:
            'Hand-breaded crunchy chicken thigh, spicy pickled jalapeños, shredded iceberg and garlic mayo.',
      ),
      MenuProduct(
        sku: 'BOC-32',
        name: 'Smoky BBQ Wings (6 Pcs)',
        category: 'Starters',
        price: 480,
        description:
            '6 pieces golden fried bone-in chicken wings tossed in thick molasses hickory BBQ glaze.',
      ),
    ];
