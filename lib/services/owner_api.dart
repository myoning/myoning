import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_service.dart';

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

/// Owner-only HTTP calls. Pulls the JWT from `AuthService` and sets the
/// Authorization header automatically. Errors return the error string from
/// the API or `null` on success.
class OwnerApi {
  final Ref ref;
  OwnerApi(this.ref);

  Future<({String? error, Map<String, dynamic>? store})> createStore(
      CreateStorePayload payload) async {
    final token = ref.read(authServiceProvider).valueOrNull?.token;
    if (token == null) return (error: 'unauthorized', store: null);

    final dio = Dio(BaseOptions(
      baseUrl: 'https://api.myoning.com',
      headers: {
        'authorization': 'Bearer $token',
        'accept': 'application/json',
      },
      validateStatus: (s) => s != null && s < 500,
    ));

    final res = await dio.post<Map<String, dynamic>>(
      '/api/owner/stores',
      data: payload.toJson(),
    );
    if (res.statusCode == 201) {
      return (error: null, store: res.data?['data'] as Map<String, dynamic>?);
    }
    return (
      error: (res.data?['error'] as String?) ?? 'unknown_error',
      store: null
    );
  }

  Future<({String? error, Map<String, dynamic>? product})> createProduct(
      String storeId, CreateProductPayload payload) async {
    final token = ref.read(authServiceProvider).valueOrNull?.token;
    if (token == null) return (error: 'unauthorized', product: null);

    final dio = Dio(BaseOptions(
      baseUrl: 'https://api.myoning.com',
      headers: {
        'authorization': 'Bearer $token',
        'accept': 'application/json',
      },
      validateStatus: (s) => s != null && s < 500,
    ));

    final res = await dio.post<Map<String, dynamic>>(
      '/api/owner/stores/$storeId/products',
      data: payload.toJson(),
    );
    if (res.statusCode == 201) {
      return (
        error: null,
        product: res.data?['data'] as Map<String, dynamic>?
      );
    }
    return (
      error: (res.data?['error'] as String?) ?? 'unknown_error',
      product: null
    );
  }
}

final ownerApiProvider = Provider<OwnerApi>((ref) => OwnerApi(ref));
