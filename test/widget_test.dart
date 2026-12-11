import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ecommerce_app_v2/features/cart/cart_provider.dart';
import 'package:ecommerce_app_v2/models/product_model.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Product model', () {
    test('parses JSON and serializes back to Map', () {
      final product = Product.fromJson({
        'id': 42,
        'title': 'Wireless Headphones',
        'description': 'Noise cancelling headphones',
        'category': 'electronics',
        'price': 99.5,
        'rating': 4.8,
        'stock': 15,
        'thumbnail': 'https://example.com/thumb.png',
        'images': ['https://example.com/1.png'],
      });

      expect(product.id, '42');
      expect(product.title, 'Wireless Headphones');
      expect(product.price, 99.5);
      expect(product.stock, 15);
      expect(product.toMap()['category'], 'electronics');
    });
  });

  group('CartProvider', () {
    const sampleProduct = Product(
      id: 'p1',
      title: 'Running Shoes',
      description: 'Lightweight running shoes',
      category: 'shoes',
      price: 50.0,
      rating: 4.5,
      stock: 10,
      thumbnail: '',
      images: [],
    );

    test('adds, updates, calculates total, and clears items', () {
      final cart = CartProvider();

      expect(cart.itemCount, 0);
      expect(cart.totalAmount, 0.0);

      cart.addToCart(sampleProduct, quantity: 2);
      expect(cart.itemCount, 2);
      expect(cart.totalAmount, 100.0);
      expect(cart.getQuantity('p1'), 2);

      cart.decreaseQuantity('p1');
      expect(cart.itemCount, 1);
      expect(cart.totalAmount, 50.0);

      cart.clearCart();
      expect(cart.itemCount, 0);
      expect(cart.totalAmount, 0.0);
    });
  });
}
