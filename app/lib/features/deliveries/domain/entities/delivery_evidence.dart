/// Prueba de entrega que se manda a la API.
class ProofOfDelivery {
  const ProofOfDelivery({
    required this.receivedBy,
    required this.signaturePath,
    required this.completedAt,
    this.receiverDocument,
    this.photoPath,
    this.notes,
    this.lat,
    this.lng,
    this.collectedAmount,
  });

  final String receivedBy;
  final String? receiverDocument;
  final String signaturePath;
  final String? photoPath;
  final String? notes;
  final double? lat;
  final double? lng;
  final DateTime completedAt;

  /// Monto cobrado (entregas contra reembolso).
  final double? collectedAmount;
}

enum IncidentReason { customerAbsent, wrongAddress, rejected, damagedPackage, unsafeZone, other }

extension IncidentReasonX on IncidentReason {
  String get label => switch (this) {
        IncidentReason.customerAbsent => 'Cliente ausente',
        IncidentReason.wrongAddress => 'Dirección incorrecta',
        IncidentReason.rejected => 'Cliente rechazó el pedido',
        IncidentReason.damagedPackage => 'Paquete dañado',
        IncidentReason.unsafeZone => 'Zona insegura / sin acceso',
        IncidentReason.other => 'Otro motivo',
      };

  String get apiCode => switch (this) {
        IncidentReason.customerAbsent => 'customer_absent',
        IncidentReason.wrongAddress => 'wrong_address',
        IncidentReason.rejected => 'rejected',
        IncidentReason.damagedPackage => 'damaged_package',
        IncidentReason.unsafeZone => 'unsafe_zone',
        IncidentReason.other => 'other',
      };
}

class IncidentReport {
  const IncidentReport({required this.reason, required this.reportedAt, this.notes, this.photoPath, this.lat, this.lng});

  final IncidentReason reason;
  final String? notes;
  final String? photoPath;
  final double? lat;
  final double? lng;
  final DateTime reportedAt;
}
