import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_exception.dart';
import '../../domain/entities/app_user.dart';
import '../models/app_user_model.dart';

class LoginResponse {
  const LoginResponse({required this.token, required this.user});
  final String token;
  final AppUser user;
}

/// Endpoints de sesión:
///   POST /auth/login   {email, password, device_name} -> {token, user}
///   GET  /auth/me      -> {user} o el usuario directo
///   POST /auth/logout
class AuthRemoteDataSource {
  const AuthRemoteDataSource(this._api);
  final ApiClient _api;

  Future<LoginResponse> login(String email, String password) async {
    final data = await _api.post(
      '/auth/login',
      auth: false,
      data: {
        'email': email,
        'password': password,
        'device_name': kIsWeb ? 'RoutePulse web' : 'RoutePulse ${Platform.operatingSystem}',
      },
    );
    if (data is! Map) throw const ApiException(ApiErrorType.unknown, 'Respuesta de inicio de sesión no válida.');
    final token = (data['token'] ?? data['access_token'] ?? (data['data'] is Map ? (data['data'] as Map)['token'] : null)) as String?;
    final userJson = data['user'] ?? (data['data'] is Map ? (data['data'] as Map)['user'] : null);
    if (token == null || token.isEmpty || userJson is! Map) {
      throw const ApiException(ApiErrorType.unknown, 'El servidor no devolvió el token de sesión.');
    }
    return LoginResponse(token: token, user: AppUserModel.fromJson(Map<String, dynamic>.from(userJson)));
  }

  Future<AppUser> me() async {
    final data = await _api.get('/auth/me');
    final json = data is Map && data['user'] is Map ? data['user'] : (data is Map && data['data'] is Map ? data['data'] : data);
    if (json is! Map) throw const ApiException(ApiErrorType.unknown, 'Respuesta de perfil no válida.');
    return AppUserModel.fromJson(Map<String, dynamic>.from(json));
  }

  Future<void> logout() => _api.post('/auth/logout');
}
