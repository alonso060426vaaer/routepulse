import 'package:test/test.dart';
import 'package:routepulse_pro/core/network/api_exception.dart';
import 'package:routepulse_pro/core/sync/queued_request.dart';
import 'package:routepulse_pro/features/auth/domain/usecases/login_user.dart';
import 'package:routepulse_pro/features/deliveries/data/models/delivery_model.dart';
import 'package:routepulse_pro/features/deliveries/domain/entities/delivery.dart';
import 'package:routepulse_pro/features/deliveries/domain/entities/route_summary.dart';
import 'package:dio/dio.dart';

void main() {
  group('Credenciales', () {
    test('valida correo y contraseña', () {
      expect(Credentials.validateEmail(''), isNotNull);
      expect(Credentials.validateEmail('conductor@'), isNotNull);
      expect(Credentials.validateEmail('ana.perez@logistica.pe'), isNull);
      expect(Credentials.validatePassword('123'), isNotNull);
      expect(Credentials.validatePassword('segura123'), isNull);
    });
  });

  group('DeliveryModel', () {
    final json = <String, dynamic>{
      'id': 981,
      'tracking_code': 'RP-000981',
      'sequence': 3,
      'status': 'in_transit',
      'customer': {'name': 'Bodega San Martín', 'phone': '+51 987 654 321'},
      'address': {'line': 'Av. Ejército 1020', 'district': 'Yanahuara', 'lat': '-16.3912', 'lng': -71.5481},
      'packages': [
        {'code': 'PKG-1'},
        {'code': 'PKG-2'},
      ],
      'cod_amount': 150.5,
      'time_window': {'from': '2026-12-01T09:00:00-05:00', 'to': '2026-12-01T11:00:00-05:00'},
    };

    test('lee el JSON de la API (snake_case, números como texto)', () {
      final d = DeliveryModel.fromJson(json);
      expect(d.id, '981');
      expect(d.status, DeliveryStatus.inTransit);
      expect(d.address.lat, closeTo(-16.3912, 1e-6));
      expect(d.packageCodes, ['PKG-1', 'PKG-2']);
      expect(d.packagesCount, 2);
      expect(d.codAmount, 150.5);
      expect(d.matchesCode('pkg-2'), isTrue);
      expect(d.matchesCode('RP-000981'), isTrue);
      expect(d.matchesCode('OTRO'), isFalse);
    });

    test('ida y vuelta por la base local conserva los datos', () {
      final d = DeliveryModel.fromJson(json).copyWith(status: DeliveryStatus.delivered, pendingSync: true);
      final back = DeliveryModel.fromJson(DeliveryModel.toJson(d));
      expect(back.status, DeliveryStatus.delivered);
      expect(back.pendingSync, isTrue);
      expect(back.customer.name, 'Bodega San Martín');
      expect(back.windowStart, d.windowStart);
    });
  });

  test('RouteSummary cuenta KPIs y avance', () {
    Delivery mk(String id, DeliveryStatus s) => Delivery(
          id: id,
          trackingCode: id,
          sequence: 1,
          status: s,
          customer: const DeliveryCustomer(name: 'X'),
          address: const DeliveryAddress(line: 'Y'),
        );
    final s = RouteSummary.from([
      mk('1', DeliveryStatus.delivered),
      mk('2', DeliveryStatus.delivered),
      mk('3', DeliveryStatus.pending),
      mk('4', DeliveryStatus.incident),
    ]);
    expect(s.total, 4);
    expect(s.completed, 2);
    expect(s.pending, 1);
    expect(s.incidents, 1);
    expect(s.progress, 0.75);
  });

  group('ApiException', () {
    DioException resp(int code, Object data) => DioException(
          requestOptions: RequestOptions(path: '/x'),
          type: DioExceptionType.badResponse,
          response: Response<dynamic>(requestOptions: RequestOptions(path: '/x'), statusCode: code, data: data),
        );

    test('422 de Laravel trae el primer error de campo', () {
      final e = ApiException.fromDio(resp(422, {
        'message': 'The given data was invalid.',
        'errors': {'received_by': ['El nombre es obligatorio.']},
      }));
      expect(e.type, ApiErrorType.validation);
      expect(e.message, 'El nombre es obligatorio.');
      expect(e.isConnectivity, isFalse);
    });

    test('sin señal se puede encolar', () {
      final e = ApiException.fromDio(DioException(requestOptions: RequestOptions(path: '/x'), type: DioExceptionType.connectionError));
      expect(e.isConnectivity, isTrue);
    });
  });

  test('QueuedRequest se guarda y se lee igual', () {
    final r = QueuedRequest(
      id: 'abc',
      kind: QueueKind.delivery,
      method: 'POST',
      path: '/driver/deliveries/1/complete',
      createdAt: DateTime.utc(2026, 12, 1, 15),
      body: {'received_by': 'Ana'},
      files: {'signature': '/tmp/firma.png'},
    );
    final back = QueuedRequest.fromRow(r.toRow());
    expect(back.kind, QueueKind.delivery);
    expect(back.body, {'received_by': 'Ana'});
    expect(back.files['signature'], '/tmp/firma.png');
    expect(back.createdAt, r.createdAt);
  });
}
