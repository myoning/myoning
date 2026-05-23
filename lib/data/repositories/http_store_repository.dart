import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../widgets/mo_status_badge.dart';
import '../models/customer.dart';
import '../models/order.dart';
import '../models/product.dart';
import '../models/review.dart';
import '../models/store.dart';
import '../mock/mock_data.dart';
import 'cache_policy.dart';
import 'store_repository.dart';
import '../../config.dart';

/// Talks to the Phoenix storefront API at `api.myoning.com`.
///
/// Read endpoints only (buyer-side). Owner-side reads still hit mock data
/// because the admin auth + write endpoints aren't built yet.
class HttpStoreRepository implements StoreRepository {
  final Dio _dio;

  HttpStoreRepository({Dio? dio, String baseUrl = kApiBaseUrl})
      : _dio = dio ??
            Dio(BaseOptions(
              baseUrl: baseUrl,
              connectTimeout: const Duration(seconds: 6),
              receiveTimeout: const Duration(seconds: 8),
              headers: {'accept': 'application/json'},
              validateStatus: (s) => s != null && s < 500,
            ));

  Future<CachedSnapshot<T>> _wrap<T>(Future<T> Function() build) async {
    final t0 = DateTime.now();
    final data = await build();
    final elapsed = DateTime.now().difference(t0);
    if (elapsed < CacheRules.minShimmer) {
      await Future<void>.delayed(CacheRules.minShimmer - elapsed);
    }
    return CachedSnapshot(
      data: data,
      fetchedAt: DateTime.now(),
      fromCache: false,
    );
  }

  /// GET /api/stores/:slug — public store details.
  /// Sends: nothing.
  /// Returns: Store or null when slug is unknown.
  /// Contract: API_CONTRACTS.md#get-stores-slug
  @override
  Future<CachedSnapshot<Store?>> getStore(String slug) {
    return _wrap(() async {
      final res = await _dio.get<Map<String, dynamic>>('/api/stores/$slug');
      if (res.statusCode == 404) return null;
      final json = res.data?['data'] as Map<String, dynamic>?;
      if (json == null) return null;
      return _storeFromJson(json);
    });
  }

  /// GET /api/stores/:slug/products
  /// Returns: visible products with variants and pickup slots, ordered.
  /// Contract: API_CONTRACTS.md#get-stores-slug-products
  @override
  Future<CachedSnapshot<List<Product>>> getProducts(String slug) {
    return _wrap(() async {
      final res =
          await _dio.get<Map<String, dynamic>>('/api/stores/$slug/products');
      final list = (res.data?['data'] as List?) ?? const [];
      return list
          .cast<Map<String, dynamic>>()
          .map(_productFromJson)
          .toList(growable: false);
    });
  }

  /// GET /api/stores/:slug/reviews
  /// Returns: reviews ordered by placed_at desc.
  /// Contract: API_CONTRACTS.md#get-stores-slug-reviews
  @override
  Future<CachedSnapshot<List<Review>>> getReviews(String slug) {
    return _wrap(() async {
      final res =
          await _dio.get<Map<String, dynamic>>('/api/stores/$slug/reviews');
      final list = (res.data?['data'] as List?) ?? const [];
      return list
          .cast<Map<String, dynamic>>()
          .map(_reviewFromJson)
          .toList(growable: false);
    });
  }

  // Owner-side: still mocked until auth + write endpoints exist.

  @override
  Future<CachedSnapshot<List<Order>>> getOrders() async {
    await Future<void>.delayed(CacheRules.mockLatency);
    return CachedSnapshot(
      data: MockData.veroOrders(),
      fetchedAt: DateTime.now(),
      fromCache: false,
    );
  }

  @override
  Future<CachedSnapshot<List<OpenCart>>> getOpenCarts() async {
    await Future<void>.delayed(CacheRules.mockLatency);
    return CachedSnapshot(
      data: MockData.openCarts(),
      fetchedAt: DateTime.now(),
      fromCache: false,
    );
  }

  @override
  Future<CachedSnapshot<List<Customer>>> getCustomers() async {
    await Future<void>.delayed(CacheRules.mockLatency);
    return CachedSnapshot(
      data: MockData.customers(),
      fetchedAt: DateTime.now(),
      fromCache: false,
    );
  }

  // ---- decoders --------------------------------------------------------

  Store _storeFromJson(Map<String, dynamic> j) => Store(
        slug: j['slug'] as String,
        name: j['name'] as String,
        emoji: (j['emoji'] as String?) ?? '🏪',
        description: (j['description'] as String?) ?? '',
        city: (j['city'] as String?) ?? '',
        building: (j['building'] as String?) ?? '',
        whatsappPhone: (j['whatsapp_phone'] as String?) ?? '',
        rating: (j['rating'] as num?)?.toDouble() ?? 0,
        reviewCount: (j['review_count'] as int?) ?? 0,
        salesCount: (j['sales_count'] as int?) ?? 0,
        yearsActive: (j['years_active'] as int?) ?? 0,
        bgColor: _parseHexColor((j['bg_color'] as String?) ?? '#F5E1C8'),
        isPaused: (j['is_paused'] as bool?) ?? false,
        leadsUsed: (j['leads_used'] as int?) ?? 0,
        leadsCap: (j['leads_cap'] as int?) ?? 1000,
        openingDays: ((j['opening_days'] as List?) ?? const [])
            .cast<String>()
            .toList(),
        pickupHours: (j['pickup_hours'] as String?) ?? '',
        policy: (j['policy'] as String?) ?? '',
        bio: (j['bio'] as String?) ?? '',
      );

  /// Public alias so other layers (OwnerApi list-products) can reuse the
  /// same JSON decoder without re-implementing it.
  Product productFromJson(Map<String, dynamic> j) => _productFromJson(j);

  Product _productFromJson(Map<String, dynamic> j) {
    final gradientHex = ((j['gradient'] as List?) ?? const [])
        .cast<String>()
        .map(_parseHexColor)
        .toList();
    return Product(
      id: j['id'] as String,
      name: j['name'] as String,
      description: (j['description'] as String?) ?? '',
      price: (j['price'] as num?)?.toInt() ?? 0,
      stock: (j['stock'] as num?)?.toInt() ?? 0,
      status: _statusFromString(j['status'] as String?),
      imageUrl: j['image_url'] as String?,
      gradient: gradientHex.length >= 2
          ? gradientHex
          : const [Color(0xFF6B4226), Color(0xFF3E2615)],
      variants: ((j['variants'] as List?) ?? const [])
          .cast<Map<String, dynamic>>()
          .map(_variantFromJson)
          .toList(),
      pickupSlots: ((j['pickup_slots'] as List?) ?? const [])
          .cast<Map<String, dynamic>>()
          .map(_slotFromJson)
          .toList(),
      visible: (j['visible'] as bool?) ?? true,
    );
  }

  ProductVariant _variantFromJson(Map<String, dynamic> j) => ProductVariant(
        id: j['id'] as String,
        name: j['name'] as String,
        priceDelta: (j['price_delta'] as num?)?.toInt() ?? 0,
        isDefault: (j['is_default'] as bool?) ?? false,
        inStock: (j['in_stock'] as bool?) ?? true,
      );

  PickupSlot _slotFromJson(Map<String, dynamic> j) => PickupSlot(
        dayLabel: j['day_label'] as String,
        hours: j['hours'] as String,
        available: (j['available'] as bool?) ?? true,
      );

  Review _reviewFromJson(Map<String, dynamic> j) => Review(
        id: j['id'] as String,
        authorName: j['author_name'] as String,
        authorInitials: j['author_initials'] as String,
        rating: (j['rating'] as num?)?.toInt() ?? 5,
        text: (j['text'] as String?) ?? '',
        placedAt: DateTime.tryParse((j['placed_at'] as String?) ?? '') ??
            DateTime.now(),
        productName: (j['product_name'] as String?) ?? '',
        reply: j['reply'] as String?,
      );

  MoStatus _statusFromString(String? s) {
    switch (s) {
      case 'available':
        return MoStatus.available;
      case 'lowstock':
        return MoStatus.lowstock;
      case 'soldout':
        return MoStatus.soldout;
      case 'oncommission':
        return MoStatus.oncommission;
      case 'hidden':
        return MoStatus.hidden;
      default:
        return MoStatus.available;
    }
  }

  Color _parseHexColor(String hex) {
    var h = hex.replaceFirst('#', '');
    if (h.length == 6) h = 'FF$h';
    return Color(int.parse(h, radix: 16));
  }
}
