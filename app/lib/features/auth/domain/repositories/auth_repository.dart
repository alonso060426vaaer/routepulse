import '../entities/app_user.dart';

abstract interface class AuthRepository {
  /// Valida credenciales contra la API, guarda el JWT cifrado y devuelve el usuario.
  Future<AppUser> login({required String email, required String password});

  /// Sesión guardada en el teléfono (o null). Si hay señal, confirma el token con /auth/me.
  Future<AppUser?> restoreSession();

  /// Cierre de sesión pedido por el conductor: borra token, ruta y cola del teléfono.
  Future<void> logout();

  /// El servidor rechazó el token (401): solo se borra el token. La ruta y la cola —con entregas
  /// firmadas sin enviar— se conservan y salen solas cuando el mismo conductor vuelve a ingresar.
  Future<void> expireSession();
}
