import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;

import '../../models/category_model.dart';
import '../../models/product_model.dart';

class ProductService {
  static const String _baseUrl = 'https://dummyjson.com';

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _productsRef =>
      _firestore.collection('products');

  CollectionReference<Map<String, dynamic>> get _categoriesRef =>
      _firestore.collection('categories');

  // --- Product Read / Search ---

  Stream<List<Product>> getProductsStream() {
    return _productsRef.snapshots().map((snapshot) {
      return snapshot.docs.map(Product.fromFirestore).toList();
    });
  }

  Future<List<Product>> getProducts() async {
    final snapshot = await _productsRef.get();
    if (snapshot.docs.isNotEmpty) {
      return snapshot.docs.map(Product.fromFirestore).toList();
    }

    // Fallback to DummyJSON read-only if Firestore has not been seeded yet.
    return _fetchDummyJsonProducts();
  }

  Future<List<Product>> searchProducts(String query) async {
    final normalized = query.trim().toLowerCase();
    final all = await getProducts();
    if (normalized.isEmpty) return all;

    return all.where((product) {
      return product.title.toLowerCase().contains(normalized) ||
          product.description.toLowerCase().contains(normalized) ||
          product.category.toLowerCase().contains(normalized);
    }).toList();
  }

  // --- Product CRUD (Admin) ---

  Future<void> addProduct(Product product) async {
    await _productsRef.add({
      ...product.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateProduct(Product product) async {
    await _productsRef.doc(product.id).update({
      ...product.toMap(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteProduct(String productId) async {
    await _productsRef.doc(productId).delete();
  }

  // --- Category Read & CRUD ---

  Stream<List<CategoryModel>> getCategoriesStream() {
    return _categoriesRef.orderBy('name').snapshots().map((snapshot) {
      return snapshot.docs.map(CategoryModel.fromFirestore).toList();
    });
  }

  Future<List<String>> getCategories() async {
    final snapshot = await _categoriesRef.orderBy('name').get();
    if (snapshot.docs.isNotEmpty) {
      return snapshot.docs
          .map((doc) => doc.data()['name']?.toString() ?? '')
          .where((name) => name.isNotEmpty)
          .toList();
    }

    // Derive categories from Firestore products if categories collection is empty
    final productsSnapshot = await _productsRef.get();
    if (productsSnapshot.docs.isNotEmpty) {
      final cats = productsSnapshot.docs
          .map((d) => d.data()['category']?.toString() ?? '')
          .where((c) => c.isNotEmpty)
          .toSet()
          .toList()
        ..sort();
      return cats;
    }

    // Fallback to DummyJSON categories
    return _fetchDummyJsonCategories();
  }

  Future<void> addCategory(String name) async {
    final normalized = name.trim().toLowerCase();
    if (normalized.isEmpty) return;

    final existing = await _categoriesRef
        .where('name', isEqualTo: normalized)
        .limit(1)
        .get();
    if (existing.docs.isNotEmpty) {
      throw Exception('Category "$normalized" already exists.');
    }

    await _categoriesRef.add({
      'name': normalized,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateCategory({
    required String categoryId,
    required String oldName,
    required String newName,
  }) async {
    final normalizedNew = newName.trim().toLowerCase();
    if (normalizedNew.isEmpty) return;

    final batch = _firestore.batch();
    batch.update(_categoriesRef.doc(categoryId), {'name': normalizedNew});

    // Update products referencing old category name
    final products = await _productsRef
        .where('category', isEqualTo: oldName)
        .get();
    for (final doc in products.docs) {
      batch.update(doc.reference, {'category': normalizedNew});
    }

    await batch.commit();
  }

  Future<void> deleteCategory(String categoryId) async {
    await _categoriesRef.doc(categoryId).delete();
  }

  // --- Seeding helper for Admin ---

  Future<int> seedSampleCatalogFromDummyJson({int limit = 30}) async {
    final products = await _fetchDummyJsonProducts(limit: limit);
    final categories = products.map((p) => p.category).toSet();

    final existingCatsSnap = await _categoriesRef.get();
    final existingCats = existingCatsSnap.docs
        .map((d) => d.data()['name']?.toString() ?? '')
        .toSet();

    final batch = _firestore.batch();
    for (final cat in categories) {
      if (cat.isNotEmpty && !existingCats.contains(cat)) {
        final docRef = _categoriesRef.doc();
        batch.set(docRef, {
          'name': cat,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    }

    for (final product in products) {
      final docRef = _productsRef.doc();
      batch.set(docRef, {
        ...product.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();
    return products.length;
  }

  // --- DummyJSON fallback ---

  Future<List<Product>> _fetchDummyJsonProducts({int limit = 100}) async {
    final url = Uri.parse('$_baseUrl/products?limit=$limit');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final List productsJson = data['products'] ?? [];
      return productsJson.map((json) => Product.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load products');
    }
  }

  Future<List<String>> _fetchDummyJsonCategories() async {
    final url = Uri.parse('$_baseUrl/products/category-list');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final List data = jsonDecode(response.body);
      return data.map((category) => category.toString()).toList();
    } else {
      throw Exception('Failed to load categories');
    }
  }
}
