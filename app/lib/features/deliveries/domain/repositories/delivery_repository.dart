import '../../../../core/sync/queued_request.dart';
import '../entities/delivery.dart';
import '../entities/delivery_evidence.dart';

class RouteLoad {
  const RouteLoad({required this.deliveries, required this.fromCache, required this.loadedAt});

  final List<Delivery> deliveries;

  /// true si el servidor no respondió y se muestra la última copia guardada en el teléfono.
  final bool fromCache;
  final DateTime loadedAt;
}

abstract interface class DeliveryRepository {
  Future<RouteLoad> getRoute(DateTime date);

  Future<Delivery?> findById(String id);

  Future<SendOutcome> completeDelivery(Delivery delivery, ProofOfDelivery proof);

  Future<SendOutcome> reportIncident(Delivery delivery, IncidentReport report);

  Future<SendOutcome> registerScan(Delivery delivery, String code, {double? lat, double? lng});
}
