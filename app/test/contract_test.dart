// Contrato app <-> backend: lee respuestas REALES guardadas del backend Laravel (routepulse_api)
// y comprueba que la app las entiende. Si el backend cambia un campo, esta prueba lo avisa.
//
// Las respuestas se regeneran corriendo la prueba de punta a punta del backend (ver su README).
//   dart test test/contract_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:routepulse_pro/features/auth/data/models/app_user_model.dart';
import 'package:routepulse_pro/features/auth/domain/entities/app_user.dart';
import 'package:routepulse_pro/features/deliveries/data/models/delivery_model.dart';
import 'package:routepulse_pro/features/deliveries/domain/entities/delivery.dart';
import 'package:routepulse_pro/features/deliveries/domain/entities/route_summary.dart';
import 'package:test/test.dart';

Map<String, dynamic> _fixture(String name) =>
    jsonDecode(File('test/fixtures/$name').readAsStringSync()) as Map<String, dynamic>;

void main() {
  group('GET /driver/deliveries', () {
    final data = (_fixture('api_route.json')['data'] as List).cast<Map<String, dynamic>>();
    final route = data.map(DeliveryModel.fromJson).toList();

    test('trae la ruta en orden de parada', () {
      expect(route, hasLength(4));
      expect(route.map((d) => d.sequence), [1, 2, 3, 4]);
      expect(route.every((d) => d.trackingCode.startsWith('RP-')), isTrue);
      expect(route.every((d) => d.address.hasCoordinates), isTrue);
    });

    test('la entrega confirmada llega cerrada y con su hora', () {
      final done = route[0];
      expect(done.status, DeliveryStatus.delivered);
      expect(done.status.isClosed, isTrue);
      expect(done.deliveredAt, isNotNull);
    });

    test('incidencia, contra entrega y bultos', () {
      final incident = route[1];
      expect(incident.status, DeliveryStatus.incident);
      expect(incident.status.isClosed, isFalse, reason: 'tras una incidencia aún se puede entregar');
      expect(incident.codAmount, 150.5);
      expect(incident.packagesCount, 2);
      expect(incident.packageCodes, hasLength(2));
      // el escáner compara sin distinguir mayúsculas
      expect(incident.matchesCode(incident.packageCodes.last.toLowerCase()), isTrue);
    });

    test('la ventana horaria con desfase -05:00 es el instante correcto', () {
      final first = route[0];
      expect(first.windowStart, isNotNull);
      expect(first.windowStart!.isUtc, isTrue);
      expect(first.windowStart!.hour, 14, reason: '09:00 en Lima = 14:00 UTC');
      expect(first.windowEnd!.difference(first.windowStart!), const Duration(hours: 2));
    });

    test('los KPIs del panel salen de esa ruta', () {
      final s = RouteSummary.from(route);
      expect(s.total, 4);
      expect(s.completed, 1);
      expect(s.incidents, 1);
      expect(s.pending, 2);
    });
  });

  group('POST /auth/login', () {
    final login = _fixture('api_login.json');

    test('trae token y un usuario que la app sabe leer', () {
      expect(login['token'], isA<String>());
      final user = AppUserModel.fromJson(Map<String, dynamic>.from(login['user'] as Map));
      expect(user.role, UserRole.driver);
      expect(user.name, isNotEmpty);
      expect(user.vehiclePlate, isNotNull);
      expect(user.company, isNotNull);
    });
  });
}
