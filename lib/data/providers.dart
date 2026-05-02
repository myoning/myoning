import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models/customer.dart';
import 'models/order.dart';
import 'models/product.dart';
import 'models/review.dart';
import 'models/store.dart';
import 'repositories/cache_policy.dart';
import 'repositories/http_store_repository.dart';
import 'repositories/store_repository.dart';

final storeRepositoryProvider = Provider<StoreRepository>((ref) {
  return HttpStoreRepository();
});

final storeProvider =
    FutureProvider.family<CachedSnapshot<Store?>, String>((ref, slug) {
  return ref.watch(storeRepositoryProvider).getStore(slug);
});

final productsProvider =
    FutureProvider.family<CachedSnapshot<List<Product>>, String>((ref, slug) {
  return ref.watch(storeRepositoryProvider).getProducts(slug);
});

final reviewsProvider =
    FutureProvider.family<CachedSnapshot<List<Review>>, String>((ref, slug) {
  return ref.watch(storeRepositoryProvider).getReviews(slug);
});

final ordersProvider =
    FutureProvider<CachedSnapshot<List<Order>>>((ref) {
  return ref.watch(storeRepositoryProvider).getOrders();
});

final openCartsProvider =
    FutureProvider<CachedSnapshot<List<OpenCart>>>((ref) {
  return ref.watch(storeRepositoryProvider).getOpenCarts();
});

final customersProvider =
    FutureProvider<CachedSnapshot<List<Customer>>>((ref) {
  return ref.watch(storeRepositoryProvider).getCustomers();
});
