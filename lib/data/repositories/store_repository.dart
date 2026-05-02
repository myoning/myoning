import 'dart:async';

import '../mock/mock_data.dart';
import '../models/customer.dart';
import '../models/order.dart';
import '../models/product.dart';
import '../models/review.dart';
import '../models/store.dart';
import 'cache_policy.dart';

/// Boundary the rest of the app talks to. The mock implementation lives
/// here for now; swapping to a real backend is one class change.
abstract class StoreRepository {
  Future<CachedSnapshot<Store?>> getStore(String slug);
  Future<CachedSnapshot<List<Product>>> getProducts(String slug);
  Future<CachedSnapshot<List<Review>>> getReviews(String slug);

  Future<CachedSnapshot<List<Order>>> getOrders();
  Future<CachedSnapshot<List<OpenCart>>> getOpenCarts();
  Future<CachedSnapshot<List<Customer>>> getCustomers();
}

class MockStoreRepository implements StoreRepository {
  // Fake in-memory cache with timestamps. Real impl would be backed by
  // shared_preferences or a SQLite/Hive store.
  final Map<String, DateTime> _fetchedAt = {};

  Future<CachedSnapshot<T>> _wrap<T>(String key, T Function() build) async {
    await Future<void>.delayed(CacheRules.mockLatency);
    final now = DateTime.now();
    final previous = _fetchedAt[key];
    final fromCache = previous != null &&
        now.difference(previous) < CacheRules.freshWindow;
    _fetchedAt[key] = now;
    return CachedSnapshot(
      data: build(),
      fetchedAt: now,
      fromCache: fromCache,
    );
  }

  @override
  Future<CachedSnapshot<Store?>> getStore(String slug) {
    return _wrap('store:$slug', () {
      if (slug == MockData.vero.slug) return MockData.vero;
      return null;
    });
  }

  @override
  Future<CachedSnapshot<List<Product>>> getProducts(String slug) {
    return _wrap('products:$slug', () {
      if (slug == MockData.vero.slug) return MockData.veroProducts;
      return const [];
    });
  }

  @override
  Future<CachedSnapshot<List<Review>>> getReviews(String slug) {
    return _wrap('reviews:$slug', () => MockData.reviews());
  }

  @override
  Future<CachedSnapshot<List<Order>>> getOrders() {
    return _wrap('orders', () => MockData.veroOrders());
  }

  @override
  Future<CachedSnapshot<List<OpenCart>>> getOpenCarts() {
    return _wrap('open-carts', () => MockData.openCarts());
  }

  @override
  Future<CachedSnapshot<List<Customer>>> getCustomers() {
    return _wrap('customers', () => MockData.customers());
  }
}
