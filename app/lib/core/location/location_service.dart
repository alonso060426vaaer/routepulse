import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

class LocationException implements Exception {
  const LocationException(this.message, {this.openSettings = false});
  final String message;

  /// true cuando el usuario negó el permiso para siempre y hay que mandarlo a Ajustes.
  final bool openSettings;

  @override
  String toString() => message;
}

/// Permisos y lecturas de GPS en un solo lugar.
class LocationService {
  Future<void> ensurePermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationException('Activa la ubicación (GPS) del teléfono.', openSettings: true);
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const LocationException('RoutePulse necesita tu ubicación para registrar las entregas.');
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationException('El permiso de ubicación está bloqueado. Actívalo en Ajustes.', openSettings: true);
    }
  }

  Future<Position> current() async {
    await ensurePermission();
    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 20)),
    );
  }

  /// Posición para guardar en una evidencia: si el GPS no responde a tiempo se usa la última conocida.
  Future<Position?> currentOrLast() async {
    try {
      return await current();
    } on LocationException {
      rethrow;
    } catch (_) {
      return Geolocator.getLastKnownPosition();
    }
  }

  /// Flujo continuo de posiciones. En Android corre como servicio en primer plano (con notificación)
  /// para que siga registrando con la pantalla apagada; en iOS usa el modo de ubicación en segundo plano.
  Stream<Position> stream({required int distanceFilterMeters}) {
    final LocationSettings settings;
    if (kIsWeb) {
      // En el navegador no hay servicio en primer plano ni modo de fondo: solo mientras la pestaña esté abierta.
      settings = LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: distanceFilterMeters);
    } else if (defaultTargetPlatform == TargetPlatform.android) {
      settings = AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: distanceFilterMeters,
        intervalDuration: const Duration(seconds: 10),
        foregroundNotificationConfig: const ForegroundNotificationConfig(
          notificationTitle: 'RoutePulse Pro',
          notificationText: 'Compartiendo tu ubicación mientras la ruta está activa',
          enableWakeLock: true,
        ),
      );
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      settings = AppleSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: distanceFilterMeters,
        activityType: ActivityType.automotiveNavigation,
        pauseLocationUpdatesAutomatically: false,
        showBackgroundLocationIndicator: true,
        allowBackgroundLocationUpdates: true,
      );
    } else {
      settings = LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: distanceFilterMeters);
    }
    return Geolocator.getPositionStream(locationSettings: settings);
  }

  Future<bool> openSettings() => Geolocator.openLocationSettings();
  Future<bool> openAppSettings() => Geolocator.openAppSettings();
}

final locationServiceProvider = Provider<LocationService>((ref) => LocationService());
