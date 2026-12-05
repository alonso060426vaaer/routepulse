import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/storage/local_database.dart';
import '../../../../core/storage/session_storage.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';
import '../models/app_user_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({required AuthRemoteDataSource remote, required SessionStorage session, required LocalDatabase db})
      : _remote = remote,
        _session = session,
        _db = db;

  final AuthRemoteDataSource _remote;
  final SessionStorage _session;
  final LocalDatabase _db;

  @override
  Future<AppUser> login({required String email, required String password}) async {
    final res = await _remote.login(email, password);
    // Si lo guardado en el teléfono es de otro conductor (su sesión venció y entró alguien más),
    // se descarta: sus operaciones irían con el token equivocado. Si es el mismo, se conserva.
    final owner = await _db.getSetting(LocalDatabase.dataOwnerKey);
    if (owner != null && owner != res.user.id) await _db.clearUserData();
    await _db.setSetting(LocalDatabase.dataOwnerKey, res.user.id);
    await _session.save(token: res.token, userJson: jsonEncode(AppUserModel.toJson(res.user)));
    return res.user;
  }

  @override
  Future<AppUser?> restoreSession() async {
    final token = await _session.readToken();
    final userJson = await _session.readUserJson();
    if (token == null || userJson == null) return null;
    final cached = AppUserModel.fromJson(Map<String, dynamic>.from(jsonDecode(userJson) as Map));
    try {
      final fresh = await _remote.me();
      await _session.save(token: token, userJson: jsonEncode(AppUserModel.toJson(fresh)));
      return fresh;
    } on ApiException catch (e) {
      if (e.type == ApiErrorType.unauthorized) {
        await _session.clear();
        return null;
      }
      return cached; // sin señal o servidor caído: se trabaja con la sesión guardada
    }
  }

  @override
  Future<void> logout() async {
    try {
      await _remote.logout();
    } on ApiException {
      // si no hay señal, el token igual se borra del teléfono
    }
    await _session.clear();
    await _db.clearUserData();
  }

  @override
  Future<void> expireSession() => _session.clear();
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(
    remote: AuthRemoteDataSource(ref.watch(apiClientProvider)),
    session: ref.watch(sessionStorageProvider),
    db: ref.watch(localDatabaseProvider),
  );
});
