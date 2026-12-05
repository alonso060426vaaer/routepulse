import '../../../../core/sync/queued_request.dart';
import '../entities/delivery.dart';
import '../entities/delivery_evidence.dart';
import '../repositories/delivery_repository.dart';

class DeliveryRuleException implements Exception {
  const DeliveryRuleException(this.message);
  final String message;
  @override
  String toString() => message;
}

class GetDriverRoute {
  const GetDriverRoute(this._repo);
  final DeliveryRepository _repo;

  Future<RouteLoad> call(DateTime date) => _repo.getRoute(date);
}

/// Reglas de negocio de una entrega confirmada.
class CompleteDelivery {
  const CompleteDelivery(this._repo);
  final DeliveryRepository _repo;

  Future<SendOutcome> call(Delivery delivery, ProofOfDelivery proof) {
    if (delivery.status.isClosed) {
      throw const DeliveryRuleException('Esta entrega ya está cerrada.');
    }
    if (proof.receivedBy.trim().length < 3) {
      throw const DeliveryRuleException('Escribe el nombre de quien recibe.');
    }
    if (proof.signaturePath.isEmpty) {
      throw const DeliveryRuleException('Falta la firma del receptor.');
    }
    if (delivery.codAmount != null && delivery.codAmount! > 0) {
      final cobrado = proof.collectedAmount ?? 0;
      if ((cobrado - delivery.codAmount!).abs() > 0.009) {
        throw const DeliveryRuleException('El monto cobrado no coincide con el monto contra entrega.');
      }
    }
    return _repo.completeDelivery(delivery, proof);
  }
}

class ReportIncident {
  const ReportIncident(this._repo);
  final DeliveryRepository _repo;

  Future<SendOutcome> call(Delivery delivery, IncidentReport report) {
    if (delivery.status.isClosed) {
      throw const DeliveryRuleException('Esta entrega ya está cerrada.');
    }
    if (report.reason == IncidentReason.other && (report.notes ?? '').trim().length < 5) {
      throw const DeliveryRuleException('Describe el motivo de la incidencia.');
    }
    return _repo.reportIncident(delivery, report);
  }
}
