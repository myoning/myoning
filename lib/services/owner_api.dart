import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/owned_store.dart';
import '../data/models/product.dart';
import '../data/repositories/http_store_repository.dart';
import 'auth_service.dart';
import '../config.dart';

class OwnerDashboard {
  final AuthOwner owner;
  final List<OwnedStore> stores;

  const OwnerDashboard({required this.owner, required this.stores});

  bool get hasStore => stores.isNotEmpty;
  OwnedStore? get firstStore => stores.isEmpty ? null : stores.first;
}

class CreateStorePayload {
  final String slug;
  final String name;
  final String emoji;
  final String? description;
  final String? city;
  final String? building;
  final String bgColor;

  const CreateStorePayload({
    required this.slug,
    required this.name,
    required this.emoji,
    this.description,
    this.city,
    this.building,
    this.bgColor = '#F5E1C8',
  });

  Map<String, dynamic> toJson() => {
        'slug': slug,
        'name': name,
        'emoji': emoji,
        if (description != null) 'description': description,
        if (city != null) 'city': city,
        if (building != null) 'building': building,
        'bg_color': bgColor,
      };
}

class CreateProductPayload {
  final String name;
  final int price;
  final String? description;
  final List<String>? gradient;

  const CreateProductPayload({
    required this.name,
    required this.price,
    this.description,
    this.gradient,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'price': price,
        if (description != null) 'description': description,
        if (gradient != null) 'gradient': gradient,
      };
}

/// HTTP boundary for owner-side calls. Pulls JWT from `AuthService` and
/// stamps the Authorization header on every request. Errors return the
/// API's error string or null on success.
class OwnerApi {
  final Ref ref;
  static const _baseUrl = kApiBaseUrl;

  OwnerApi(this.ref);

  Dio _authedDio() {
    final token = ref.read(authServiceProvider).valueOrNull?.token;
    return Dio(BaseOptions(
      baseUrl: _baseUrl,
      headers: {
        if (token != null) 'authorization': 'Bearer $token',
        'accept': 'application/json',
      },
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 10),
      validateStatus: (s) => s != null && s < 500,
    ));
  }

  /// GET /api/owner/me — owner identity + their stores with counts.
  Future<OwnerDashboard?> loadMe() async {
    final res = await _authedDio().get<Map<String, dynamic>>('/api/owner/me');
    if (res.statusCode != 200 || res.data == null) return null;
    return OwnerDashboard(
      owner: AuthOwner.fromJson(res.data!['owner'] as Map<String, dynamic>),
      stores: ((res.data!['stores'] as List?) ?? [])
          .cast<Map<String, dynamic>>()
          .map(OwnedStore.fromJson)
          .toList(),
    );
  }

  /// GET /api/stores/:slug/available — public, no auth needed.
  Future<bool> slugAvailable(String slug) async {
    if (slug.isEmpty) return false;
    final dio = Dio(BaseOptions(
      baseUrl: _baseUrl,
      headers: {'accept': 'application/json'},
      validateStatus: (s) => s != null && s < 500,
    ));
    final res = await dio.get<Map<String, dynamic>>('/api/stores/$slug/available');
    if (res.statusCode != 200 || res.data == null) return false;
    return (res.data!['available'] as bool?) ?? false;
  }

  /// POST /api/owner/stores — returns ({error, store}).
  Future<({String? error, OwnedStore? store})> createStore(
      CreateStorePayload payload) async {
    final res = await _authedDio()
        .post<Map<String, dynamic>>('/api/owner/stores', data: payload.toJson());
    if (res.statusCode == 201 && res.data?['data'] != null) {
      return (
        error: null,
        store: OwnedStore.fromJson(res.data!['data'] as Map<String, dynamic>)
      );
    }
    return (
      error: (res.data?['error'] as String?) ?? 'unknown_error',
      store: null
    );
  }

  /// GET /api/owner/stores/:id/products
  Future<List<Product>> listProducts(String storeId) async {
    final res = await _authedDio()
        .get<Map<String, dynamic>>('/api/owner/stores/$storeId/products');
    if (res.statusCode != 200) return const [];
    final list = (res.data?['data'] as List?) ?? const [];
    final repo = HttpStoreRepository();
    return list
        .cast<Map<String, dynamic>>()
        .map((j) => repo.productFromJson(j))
        .toList(growable: false);
  }

  /// POST /api/owner/stores/:id/products
  Future<({String? error})> createProduct(
      String storeId, CreateProductPayload payload) async {
    final res = await _authedDio().post<Map<String, dynamic>>(
      '/api/owner/stores/$storeId/products',
      data: payload.toJson(),
    );
    if (res.statusCode == 201) return (error: null);
    return (error: (res.data?['error'] as String?) ?? 'unknown_error');
  }

  /// PATCH /api/owner/stores/:id/products/:productId — edit any product field.
  Future<({String? error})> updateProduct(
      String storeId, String productId, Map<String, dynamic> fields) async {
    final res = await _authedDio().patch<Map<String, dynamic>>(
      '/api/owner/stores/$storeId/products/$productId',
      data: fields,
    );
    if (res.statusCode == 200) return (error: null);
    return (error: (res.data?['error'] as String?) ?? 'unknown_error');
  }

  /// DELETE /api/owner/stores/:id/products/:productId
  Future<({String? error})> deleteProduct(
      String storeId, String productId) async {
    final res = await _authedDio()
        .delete<dynamic>('/api/owner/stores/$storeId/products/$productId');
    if (res.statusCode == 204 || res.statusCode == 200) return (error: null);
    return (error: 'unknown_error');
  }

  /// PATCH /api/owner/stores/:id — edit store settings.
  Future<({String? error})> updateStore(
      String storeId, Map<String, dynamic> fields) async {
    final res = await _authedDio()
        .patch<Map<String, dynamic>>('/api/owner/stores/$storeId', data: fields);
    if (res.statusCode == 200) return (error: null);
    return (error: (res.data?['error'] as String?) ?? 'unknown_error');
  }
}

final ownerApiProvider = Provider<OwnerApi>((ref) => OwnerApi(ref));

/// Loads /api/owner/me. Auto-refreshes whenever auth state changes (login
/// or logout). Used by the admin shell + onboarding "ya tienes tienda"
/// detection.
final ownerDashboardProvider = FutureProvider<OwnerDashboard?>((ref) async {
  final auth = ref.watch(authServiceProvider).valueOrNull;
  if (auth == null || !auth.isAuthenticated) return null;
  return ref.read(ownerApiProvider).loadMe();
});

/// Loads products of the active owner's first store.
final ownerProductsProvider =
    FutureProvider.family<List<Product>, String>((ref, storeId) {
  return ref.read(ownerApiProvider).listProducts(storeId);
});
