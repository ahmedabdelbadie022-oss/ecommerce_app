import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/cart_item_model.dart';
import '../../models/product_model.dart';

class CartProvider extends ChangeNotifier {
  static const String _storageKey = 'shopping_cart_items';
  final Map<String, CartItem> _items = {};

  Map<String, CartItem> get items => Map.unmodifiable(_items);

  int get itemCount {
    return _items.values.fold(
      0,
      (total, item) => total + item.quantity,
    );
  }

  double get totalAmount {
    return _items.values.fold(
      0.0,
      (total, item) => total + item.totalPrice,
    );
  }

  Future<void> loadCart() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) return;

      final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
      _items.clear();
      for (final entry in decoded) {
        if (entry is! Map<String, dynamic>) continue;
        final productJson = entry['product'];
        if (productJson is! Map<String, dynamic>) continue;
        final product = Product.fromJson(productJson);
        final quantity = (entry['quantity'] as num?)?.toInt() ?? 1;
        if (product.id.isNotEmpty && quantity > 0) {
          _items[product.id] = CartItem(product: product, quantity: quantity);
        }
      }
      notifyListeners();
    } catch (_) {
      // Ignore corrupted local cache
    }
  }

  Future<void> _saveCart() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(
        _items.values
            .map(
              (item) => {
                'product': item.product.toJson(),
                'quantity': item.quantity,
              },
            )
            .toList(),
      );
      await prefs.setString(_storageKey, encoded);
    } catch (_) {
      // Ignore persistence errors in non-plugin environments (e.g. unit tests)
    }
  }

  void addToCart(Product product, {int quantity = 1}) {
    if (quantity <= 0) return;
    final productId = product.id;

    if (_items.containsKey(productId)) {
      _items[productId]!.quantity += quantity;
    } else {
      _items[productId] = CartItem(product: product, quantity: quantity);
    }

    notifyListeners();
    _saveCart();
  }

  void decreaseQuantity(String productId) {
    if (!_items.containsKey(productId)) return;

    if (_items[productId]!.quantity > 1) {
      _items[productId]!.quantity--;
    } else {
      _items.remove(productId);
    }

    notifyListeners();
    _saveCart();
  }

  void removeFromCart(String productId) {
    _items.remove(productId);
    notifyListeners();
    _saveCart();
  }

  void clearCart() {
    _items.clear();
    notifyListeners();
    _saveCart();
  }

  int getQuantity(String productId) {
    return _items[productId]?.quantity ?? 0;
  }
}
