import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';

class AuthOwner {
  final String id;
  final String phoneE164;
  final String? displayName;

  const AuthOwner({
    required this.id,
    required this.phoneE164,
    this.displayName,
  });

  factory AuthOwner.fromJson(Map<String, dynamic> j) => AuthOwner(
    id: j['id'] as String,
    phoneE164: j['phone_e164'] as String,
    displayName: j['display_name'] as String?,
  );
}

class AuthState {
  final AuthOwner? owner;
  final String? token;

  const AuthState({this.owner, this.token});

  bool get isAuthenticated => token != null && owner != null;

  AuthState copyWith({AuthOwner? owner, String? token, bool clear = false}) {
    if (clear) return const AuthState();
    return AuthState(owner: owner ?? this.owner, token: token ?? this.token);
  }
}

class AuthService extends AsyncNotifier<AuthState> {
  static const _tokenKey = 'auth_token';
  late final Dio _dio;

  Dio _build() {
    return Dio(
      BaseOptions(
        baseUrl: kApiBaseUrl,
        connectTimeout: const Duration(seconds: 8),
        receiveTimeout: const Duration(seconds: 10),
        headers: {'accept': 'application/json'},
        validateStatus: (s) => s != null && s < 500,
      ),
    );
  }

  @override
  Future<AuthState> build() async {
    _dio = _build();
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    if (token == null) return const AuthState();

    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '/api/auth/me',
        options: Options(headers: {'authorization': 'Bearer $token'}),
      );
      final owner = res.data?['owner'];
      if (res.statusCode == 200 && owner is Map<String, dynamic>) {
        return AuthState(owner: AuthOwner.fromJson(owner), token: token);
      }
      // Only a definitive 401 means the token is invalid — clear it then.
      if (res.statusCode == 401) {
        await prefs.remove(_tokenKey);
        return const AuthState();
      }
      // 5xx / malformed body: keep the token, just don't authenticate now.
      return AuthState(token: token);
    } on DioException {
      // Network/timeout blip — never discard the session over it.
      return AuthState(token: token);
    }
  }

  /// POST /api/auth/request-otp
  Future<Object?> requestOtp(String phoneE164) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/auth/request-otp',
      data: {'phone': phoneE164},
    );
    if (res.statusCode == 200) return null;
    return res.data?['error'] ?? 'unknown_error';
  }

  /// POST /api/auth/verify-otp — on success, persists token and updates state.
  Future<Object?> verifyOtp(String phoneE164, String code) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/auth/verify-otp',
      data: {'phone': phoneE164, 'code': code},
    );
    if (res.statusCode == 200 && res.data != null) {
      final token = res.data!['token'] as String;
      final owner = AuthOwner.fromJson(
        res.data!['owner'] as Map<String, dynamic>,
      );
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, token);
      state = AsyncData(AuthState(owner: owner, token: token));
      return null;
    }
    return res.data?['error'] ?? 'unknown_error';
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    state = const AsyncData(AuthState());
  }

  Dio get dio => _dio;
}

final authServiceProvider = AsyncNotifierProvider<AuthService, AuthState>(
  AuthService.new,
);
