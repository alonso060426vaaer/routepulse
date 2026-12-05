import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/sync/sync_service.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/usecases/login_user.dart';

enum AuthStatus { checking, signedOut, signingIn, signedIn }

class AuthState {
  const AuthState(this.status, {this.user, this.error});

  final AuthStatus status;
  final AppUser? user;
  final String? error;

  bool get isBusy => status == AuthStatus.checking || status == AuthStatus.signingIn;
}

class AuthController extends Notifier<AuthState> {
  StreamSubscription<void>? _expiredSub;

  @override
  AuthState build() {
    _expiredSub = ref.read(sessionEventsProvider).expired.listen((_) => _onExpired());
    ref.onDispose(() => _expiredSub?.cancel());
    Future.microtask(_restore);
    return const AuthState(AuthStatus.checking);
  }

  Future<void> _restore() async {
    try {
      final user = await ref.read(authRepositoryProvider).restoreSession();
      state = user == null ? const AuthState(AuthStatus.signedOut) : AuthState(AuthStatus.signedIn, user: user);
    } catch (_) {
      state = const AuthState(AuthStatus.signedOut);
    }
  }

  Future<void> login(String email, String password) async {
    if (state.status == AuthStatus.signingIn) return;
    state = const AuthState(AuthStatus.signingIn);
    try {
      final user = await LoginUser(ref.read(authRepositoryProvider))(email: email, password: password);
      state = AuthState(AuthStatus.signedIn, user: user);
      // Lo que se quedó en la cola cuando venció la sesión sale ya, sin esperar el siguiente ciclo.
      unawaited(ref.read(syncServiceProvider).syncNow(force: true));
    } on ApiException catch (e) {
      final message = switch (e.type) {
        ApiErrorType.unauthorized || ApiErrorType.validation => e.message.isEmpty ? 'Correo o contraseña incorrectos.' : e.message,
        ApiErrorType.network => 'Sin conexión. Para ingresar la primera vez necesitas internet.',
        _ => e.message,
      };
      state = AuthState(AuthStatus.signedOut, error: message);
    } on ArgumentError catch (e) {
      state = AuthState(AuthStatus.signedOut, error: '${e.message}');
    } catch (e) {
      state = AuthState(AuthStatus.signedOut, error: 'No se pudo iniciar sesión: $e');
    }
  }

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout();
    state = const AuthState(AuthStatus.signedOut);
  }

  Future<void> _onExpired() async {
    if (state.status != AuthStatus.signedIn) return;
    // Antes esto llamaba a logout() y borraba la cola: se perdían entregas firmadas sin señal.
    await ref.read(authRepositoryProvider).expireSession();
    state = const AuthState(
      AuthStatus.signedOut,
      error: 'Tu sesión venció. Vuelve a ingresar: lo que quedó pendiente se enviará solo.',
    );
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(AuthController.new);

/// Atajo para pantallas que necesitan al usuario ya autenticado.
final currentUserProvider = Provider<AppUser?>((ref) => ref.watch(authControllerProvider).user);
