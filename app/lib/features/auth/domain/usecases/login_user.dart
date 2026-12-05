import '../entities/app_user.dart';
import '../repositories/auth_repository.dart';

/// Reglas del formulario de acceso. La misma validación usa la pantalla y el caso de uso.
abstract final class Credentials {
  static final _email = RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$');

  static String? validateEmail(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Escribe tu correo corporativo';
    if (!_email.hasMatch(v)) return 'Correo no válido';
    return null;
  }

  static String? validatePassword(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Escribe tu contraseña';
    if (v.length < 6) return 'Mínimo 6 caracteres';
    return null;
  }
}

class LoginUser {
  const LoginUser(this._repository);
  final AuthRepository _repository;

  Future<AppUser> call({required String email, required String password}) {
    final error = Credentials.validateEmail(email) ?? Credentials.validatePassword(password);
    if (error != null) throw ArgumentError(error);
    return _repository.login(email: email.trim().toLowerCase(), password: password);
  }
}
