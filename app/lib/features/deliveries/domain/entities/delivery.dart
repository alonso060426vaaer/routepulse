enum DeliveryStatus { pending, inTransit, delivered, incident, failed }

extension DeliveryStatusX on DeliveryStatus {
  String get label => switch (this) {
        DeliveryStatus.pending => 'Pendiente',
        DeliveryStatus.inTransit => 'En camino',
        DeliveryStatus.delivered => 'Entregado',
        DeliveryStatus.incident => 'Incidencia',
        DeliveryStatus.failed => 'No entregado',
      };

  String get apiValue => switch (this) {
        DeliveryStatus.pending => 'pending',
        DeliveryStatus.inTransit => 'in_transit',
        DeliveryStatus.delivered => 'delivered',
        DeliveryStatus.incident => 'incident',
        DeliveryStatus.failed => 'failed',
      };

  /// Ya no se puede volver a confirmar ni reportar.
  bool get isClosed => this == DeliveryStatus.delivered || this == DeliveryStatus.failed;

  bool get isOpen => this == DeliveryStatus.pending || this == DeliveryStatus.inTransit;

  static DeliveryStatus fromApi(String? value) => switch ((value ?? '').toLowerCase()) {
        'in_transit' || 'in-transit' || 'en_camino' || 'on_route' => DeliveryStatus.inTransit,
        'delivered' || 'completed' || 'entregado' => DeliveryStatus.delivered,
        'incident' || 'issue' || 'incidencia' => DeliveryStatus.incident,
        'failed' || 'returned' || 'cancelled' || 'no_entregado' => DeliveryStatus.failed,
        _ => DeliveryStatus.pending,
      };
}

class DeliveryCustomer {
  const DeliveryCustomer({required this.name, this.phone, this.document});
  final String name;
  final String? phone;
  final String? document;
}

class DeliveryAddress {
  const DeliveryAddress({required this.line, this.district, this.reference, this.lat, this.lng});

  final String line;
  final String? district;
  final String? reference;
  final double? lat;
  final double? lng;

  bool get hasCoordinates => lat != null && lng != null;

  String get full => [line, if (district != null && district!.isNotEmpty) district].join(', ');
}

class Delivery {
  const Delivery({
    required this.id,
    required this.trackingCode,
    required this.sequence,
    required this.status,
    required this.customer,
    required this.address,
    this.packageCodes = const [],
    this.packagesCount = 1,
    this.codAmount,
    this.notes,
    this.windowStart,
    this.windowEnd,
    this.deliveredAt,
    this.updatedAt,
    this.pendingSync = false,
  });

  final String id;
  final String trackingCode;
  final int sequence;
  final DeliveryStatus status;
  final DeliveryCustomer customer;
  final DeliveryAddress address;

  /// Códigos de barras/QR de cada bulto (para verificar con el escáner).
  final List<String> packageCodes;
  final int packagesCount;

  /// Monto a cobrar contra entrega (null si ya está pagado).
  final double? codAmount;
  final String? notes;
  final DateTime? windowStart;
  final DateTime? windowEnd;
  final DateTime? deliveredAt;
  final DateTime? updatedAt;

  /// Cambiado en el teléfono y aún no enviado al servidor.
  final bool pendingSync;

  /// ¿El código escaneado corresponde a esta entrega?
  bool matchesCode(String code) {
    final c = code.trim().toUpperCase();
    return trackingCode.toUpperCase() == c || packageCodes.any((p) => p.toUpperCase() == c);
  }

  Delivery copyWith({DeliveryStatus? status, DateTime? deliveredAt, bool? pendingSync, DateTime? updatedAt}) {
    return Delivery(
      id: id,
      trackingCode: trackingCode,
      sequence: sequence,
      status: status ?? this.status,
      customer: customer,
      address: address,
      packageCodes: packageCodes,
      packagesCount: packagesCount,
      codAmount: codAmount,
      notes: notes,
      windowStart: windowStart,
      windowEnd: windowEnd,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      updatedAt: updatedAt ?? this.updatedAt,
      pendingSync: pendingSync ?? this.pendingSync,
    );
  }
}
