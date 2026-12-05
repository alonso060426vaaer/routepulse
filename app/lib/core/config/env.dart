/// Configuración que llega al compilar con --dart-define (nada de direcciones escritas en el código).
///
/// flutter run --dart-define=API_URL=https://api.tuempresa.com/api/v1
/// flutter build apk --release --dart-define=API_URL=https://api.tuempresa.com/api/v1
abstract final class Env {
  /// URL base de la API REST (Laravel o .NET), terminada en la versión: .../api/v1
  static const String apiBaseUrl = String.fromEnvironment('API_URL');

  /// Cada cuántos segundos se intenta vaciar la cola de sincronización.
  static const int syncIntervalSeconds = int.fromEnvironment('SYNC_SECONDS', defaultValue: 45);

  /// Cada cuántos metros se registra un punto GPS mientras la ruta está activa.
  static const int trackingDistanceMeters = int.fromEnvironment('TRACKING_METERS', defaultValue: 25);

  static bool get isConfigured => apiBaseUrl.trim().isNotEmpty;
}
