import '../../domain/entities/delivery.dart';

/// JSON <-> entidad. Acepta snake_case (Laravel) y camelCase (.NET) para no atar la app a un backend.
abstract final class DeliveryModel {
  static Delivery fromJson(Map<String, dynamic> j) {
    final customer = _map(j['customer']) ?? const <String, dynamic>{};
    final address = _map(j['address']) ?? const <String, dynamic>{};
    final window = _map(j['time_window'] ?? j['timeWindow']);
    final packages = j['packages'];
    final codes = <String>[
      if (packages is List)
        for (final p in packages)
          if (p is Map && (p['code'] ?? p['barcode']) != null) '${p['code'] ?? p['barcode']}' else if (p is String) p,
    ];
    return Delivery(
      id: '${j['id']}',
      trackingCode: '${j['tracking_code'] ?? j['trackingCode'] ?? j['code'] ?? j['id']}',
      sequence: _int(j['sequence'] ?? j['stop_number'] ?? j['order']) ?? 0,
      status: DeliveryStatusX.fromApi('${j['status'] ?? ''}'),
      customer: DeliveryCustomer(
        name: '${customer['name'] ?? j['customer_name'] ?? 'Cliente'}',
        phone: _str(customer['phone'] ?? j['customer_phone']),
        document: _str(customer['document'] ?? customer['dni']),
      ),
      address: DeliveryAddress(
        line: '${address['line'] ?? address['street'] ?? j['address_line'] ?? ''}',
        district: _str(address['district'] ?? address['city']),
        reference: _str(address['reference'] ?? address['notes']),
        lat: _double(address['lat'] ?? address['latitude']),
        lng: _double(address['lng'] ?? address['longitude']),
      ),
      packageCodes: codes,
      packagesCount: _int(j['packages_count'] ?? j['packagesCount']) ?? (codes.isEmpty ? 1 : codes.length),
      codAmount: _double(j['cod_amount'] ?? j['codAmount']),
      notes: _str(j['notes']),
      windowStart: _date(window?['from'] ?? j['window_start']),
      windowEnd: _date(window?['to'] ?? j['window_end']),
      deliveredAt: _date(j['delivered_at'] ?? j['deliveredAt']),
      updatedAt: _date(j['updated_at'] ?? j['updatedAt']),
      pendingSync: j['_pending_sync'] == true,
    );
  }

  /// Forma en que se guarda en SQLite (misma estructura que la API, así fromJson sirve para ambos).
  static Map<String, dynamic> toJson(Delivery d) => {
        'id': d.id,
        'tracking_code': d.trackingCode,
        'sequence': d.sequence,
        'status': d.status.apiValue,
        'customer': {'name': d.customer.name, 'phone': d.customer.phone, 'document': d.customer.document},
        'address': {
          'line': d.address.line,
          'district': d.address.district,
          'reference': d.address.reference,
          'lat': d.address.lat,
          'lng': d.address.lng,
        },
        'packages': [for (final c in d.packageCodes) {'code': c}],
        'packages_count': d.packagesCount,
        'cod_amount': d.codAmount,
        'notes': d.notes,
        'time_window': {'from': d.windowStart?.toIso8601String(), 'to': d.windowEnd?.toIso8601String()},
        'delivered_at': d.deliveredAt?.toIso8601String(),
        'updated_at': d.updatedAt?.toIso8601String(),
        '_pending_sync': d.pendingSync,
      };

  static Map<String, dynamic>? _map(Object? v) => v is Map ? Map<String, dynamic>.from(v) : null;
  static String? _str(Object? v) => v == null || '$v'.trim().isEmpty ? null : '$v';
  static int? _int(Object? v) => v is int ? v : int.tryParse('${v ?? ''}');
  static double? _double(Object? v) => v is num ? v.toDouble() : double.tryParse('${v ?? ''}');
  static DateTime? _date(Object? v) => v == null ? null : DateTime.tryParse('$v');
}
