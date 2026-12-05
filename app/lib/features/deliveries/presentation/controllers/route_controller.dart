import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/sync/queued_request.dart';
import '../../../../core/sync/sync_service.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/repositories/delivery_repository_impl.dart';
import '../../domain/entities/delivery.dart';
import '../../domain/entities/delivery_evidence.dart';
import '../../domain/entities/route_summary.dart';
import '../../domain/repositories/delivery_repository.dart';
import '../../domain/usecases/delivery_usecases.dart';

class RouteState {
  const RouteState({required this.date, required this.deliveries, required this.fromCache, required this.loadedAt});

  final DateTime date;
  final List<Delivery> deliveries;
  final bool fromCache;
  final DateTime loadedAt;

  RouteSummary get summary => RouteSummary.from(deliveries);

  RouteState replace(Delivery updated) => RouteState(
        date: date,
        deliveries: [for (final d in deliveries) d.id == updated.id ? updated : d],
        fromCache: fromCache,
        loadedAt: loadedAt,
      );
}

/// Ruta del día del conductor: carga, refresca y aplica en pantalla lo que se confirma en campo.
class RouteController extends AsyncNotifier<RouteState> {
  StreamSubscription<Set<QueueKind>>? _syncSub;

  DeliveryRepository get _repo => ref.read(deliveryRepositoryProvider);

  @override
  Future<RouteState> build() async {
    // Si entra otro conductor, la ruta se vuelve a cargar desde cero.
    ref.watch(currentUserProvider.select((u) => u?.id));
    // Cuando la cola envía entregas o incidencias pendientes, se recarga la ruta del servidor.
    _syncSub ??= ref.read(syncServiceProvider).synced.listen((kinds) {
      if (kinds.contains(QueueKind.delivery) || kinds.contains(QueueKind.incident)) refresh(silent: true);
    });
    ref.onDispose(() {
      _syncSub?.cancel();
      _syncSub = null;
    });
    return _load(DateTime.now());
  }

  Future<RouteState> _load(DateTime date) async {
    final load = await GetDriverRoute(_repo)(date);
    return RouteState(date: date, deliveries: load.deliveries, fromCache: load.fromCache, loadedAt: load.loadedAt);
  }

  Future<void> refresh({bool silent = false}) async {
    final date = state.asData?.value.date ?? DateTime.now();
    if (!silent) state = const AsyncLoading<RouteState>();
    state = await AsyncValue.guard(() => _load(date));
  }

  Future<SendOutcome> complete(Delivery delivery, ProofOfDelivery proof) async {
    final outcome = await CompleteDelivery(_repo)(delivery, proof);
    _applyLocal(delivery.copyWith(
      status: DeliveryStatus.delivered,
      deliveredAt: proof.completedAt,
      pendingSync: outcome == SendOutcome.queued,
    ));
    return outcome;
  }

  Future<SendOutcome> reportIncident(Delivery delivery, IncidentReport report) async {
    final outcome = await ReportIncident(_repo)(delivery, report);
    _applyLocal(delivery.copyWith(status: DeliveryStatus.incident, pendingSync: outcome == SendOutcome.queued));
    return outcome;
  }

  Future<SendOutcome> registerScan(Delivery delivery, String code, {double? lat, double? lng}) async {
    final outcome = await _repo.registerScan(delivery, code, lat: lat, lng: lng);
    // Igual que el servidor: el primer escaneo pone la entrega «en camino» (sin esperar a recargar la ruta).
    final current = deliveryFromState(delivery.id) ?? delivery;
    if (current.status == DeliveryStatus.pending) {
      _applyLocal(current.copyWith(status: DeliveryStatus.inTransit));
    }
    return outcome;
  }

  Delivery? deliveryFromState(String id) {
    for (final d in state.asData?.value.deliveries ?? const <Delivery>[]) {
      if (d.id == id) return d;
    }
    return null;
  }

  /// Busca en la ruta cargada la entrega a la que pertenece un código escaneado.
  Delivery? findByCode(String code) {
    final list = state.asData?.value.deliveries ?? const <Delivery>[];
    for (final d in list) {
      if (d.matchesCode(code)) return d;
    }
    return null;
  }

  void _applyLocal(Delivery updated) {
    final current = state.asData?.value;
    if (current != null) state = AsyncData(current.replace(updated));
  }
}

final routeControllerProvider = AsyncNotifierProvider<RouteController, RouteState>(RouteController.new);

enum DeliveryFilter { all, pending, inTransit, delivered, incident }

extension DeliveryFilterX on DeliveryFilter {
  String get label => switch (this) {
        DeliveryFilter.all => 'Todas',
        DeliveryFilter.pending => 'Por visitar',
        DeliveryFilter.inTransit => 'En camino',
        DeliveryFilter.delivered => 'Entregadas',
        DeliveryFilter.incident => 'Incidencias',
      };

  /// "Por visitar" incluye las que ya están en camino: es lo mismo que cuenta el KPI.
  bool accepts(Delivery d) => switch (this) {
        DeliveryFilter.all => true,
        DeliveryFilter.pending => d.status.isOpen,
        DeliveryFilter.inTransit => d.status == DeliveryStatus.inTransit,
        DeliveryFilter.delivered => d.status == DeliveryStatus.delivered,
        DeliveryFilter.incident => d.status == DeliveryStatus.incident || d.status == DeliveryStatus.failed,
      };
}

class DeliveryFilterController extends Notifier<DeliveryFilter> {
  @override
  DeliveryFilter build() => DeliveryFilter.all;

  void set(DeliveryFilter filter) => state = filter;
}

final deliveryFilterProvider = NotifierProvider<DeliveryFilterController, DeliveryFilter>(DeliveryFilterController.new);

/// Lista ya filtrada para el dashboard.
final filteredDeliveriesProvider = Provider<AsyncValue<List<Delivery>>>((ref) {
  final filter = ref.watch(deliveryFilterProvider);
  return ref.watch(routeControllerProvider).whenData((r) => r.deliveries.where(filter.accepts).toList());
});

/// Una entrega por id, siempre la versión más reciente que hay en pantalla.
final deliveryByIdProvider = Provider.family<Delivery?, String>((ref, id) {
  final route = ref.watch(routeControllerProvider).asData?.value;
  if (route == null) return null;
  for (final d in route.deliveries) {
    if (d.id == id) return d;
  }
  return null;
});
