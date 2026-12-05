import 'delivery.dart';

/// Indicadores del día que se muestran en las tarjetas KPI.
class RouteSummary {
  const RouteSummary({required this.total, required this.completed, required this.pending, required this.incidents});

  factory RouteSummary.from(List<Delivery> deliveries) {
    var completed = 0;
    var pending = 0;
    var incidents = 0;
    for (final d in deliveries) {
      switch (d.status) {
        case DeliveryStatus.delivered:
          completed++;
        case DeliveryStatus.pending:
        case DeliveryStatus.inTransit:
          pending++;
        case DeliveryStatus.incident:
        case DeliveryStatus.failed:
          incidents++;
      }
    }
    return RouteSummary(total: deliveries.length, completed: completed, pending: pending, incidents: incidents);
  }

  final int total;
  final int completed;
  final int pending;
  final int incidents;

  /// Avance de la ruta: entregadas + cerradas con incidencia sobre el total.
  double get progress => total == 0 ? 0 : (completed + incidents) / total;
  double get successRate => total == 0 ? 0 : completed / total;
}
