import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/storage/local_database.dart';
import '../../../../core/sync/queued_request.dart';
import '../../domain/entities/delivery.dart';
import '../../domain/entities/delivery_evidence.dart';
import '../../domain/repositories/delivery_repository.dart';
import '../datasources/delivery_local_datasource.dart';
import '../datasources/delivery_remote_datasource.dart';

/// Primero el servidor; si no responde, la copia del teléfono. Las operaciones de campo
/// pasan por ApiClient.sendOrQueue: llegan ya o quedan en la cola y se envían solas.
class DeliveryRepositoryImpl implements DeliveryRepository {
  DeliveryRepositoryImpl({required ApiClient api, required DeliveryRemoteDataSource remote, required DeliveryLocalDataSource local})
      : _api = api,
        _remote = remote,
        _local = local;

  final ApiClient _api;
  final DeliveryRemoteDataSource _remote;
  final DeliveryLocalDataSource _local;

  @override
  Future<RouteLoad> getRoute(DateTime date) async {
    try {
      final fresh = await _remote.fetchRoute(date);
      final merged = await _local.saveRoute(date, fresh);
      return RouteLoad(deliveries: merged, fromCache: false, loadedAt: DateTime.now());
    } on ApiException catch (e) {
      if (!e.isConnectivity && e.type != ApiErrorType.server) rethrow;
      final cached = await _local.readRoute(date);
      if (cached.isEmpty) rethrow;
      return RouteLoad(deliveries: cached, fromCache: true, loadedAt: DateTime.now());
    }
  }

  @override
  Future<Delivery?> findById(String id) async {
    final local = await _local.findById(id);
    if (local != null) return local;
    try {
      return await _remote.fetchOne(id);
    } on ApiException catch (e) {
      if (e.type == ApiErrorType.notFound) return null;
      rethrow;
    }
  }

  @override
  Future<SendOutcome> completeDelivery(Delivery delivery, ProofOfDelivery proof) async {
    final request = QueuedRequest(
      id: ApiClient.newOperationId(),
      kind: QueueKind.delivery,
      method: 'POST',
      path: '/driver/deliveries/${delivery.id}/complete',
      referenceId: delivery.id,
      createdAt: DateTime.now(),
      body: {
        'received_by': proof.receivedBy.trim(),
        'receiver_document': proof.receiverDocument,
        'notes': proof.notes,
        'lat': proof.lat,
        'lng': proof.lng,
        'collected_amount': proof.collectedAmount,
        'completed_at': proof.completedAt.toUtc().toIso8601String(),
      },
      files: {
        'signature': proof.signaturePath,
        if (proof.photoPath != null) 'photo': proof.photoPath!,
      },
    );
    final outcome = await _api.sendOrQueue(request);
    await _local.saveLocalChange(
      delivery.copyWith(status: DeliveryStatus.delivered, deliveredAt: proof.completedAt),
      pendingSync: outcome == SendOutcome.queued,
    );
    return outcome;
  }

  @override
  Future<SendOutcome> reportIncident(Delivery delivery, IncidentReport report) async {
    final request = QueuedRequest(
      id: ApiClient.newOperationId(),
      kind: QueueKind.incident,
      method: 'POST',
      path: '/driver/deliveries/${delivery.id}/incidents',
      referenceId: delivery.id,
      createdAt: DateTime.now(),
      body: {
        'reason': report.reason.apiCode,
        'notes': report.notes,
        'lat': report.lat,
        'lng': report.lng,
        'reported_at': report.reportedAt.toUtc().toIso8601String(),
      },
      files: {if (report.photoPath != null) 'photo': report.photoPath!},
    );
    final outcome = await _api.sendOrQueue(request);
    await _local.saveLocalChange(delivery.copyWith(status: DeliveryStatus.incident), pendingSync: outcome == SendOutcome.queued);
    return outcome;
  }

  @override
  Future<SendOutcome> registerScan(Delivery delivery, String code, {double? lat, double? lng}) {
    return _api.sendOrQueue(
      QueuedRequest(
        id: ApiClient.newOperationId(),
        kind: QueueKind.scan,
        method: 'POST',
        path: '/driver/deliveries/${delivery.id}/scans',
        referenceId: delivery.id,
        createdAt: DateTime.now(),
        body: {'code': code, 'lat': lat, 'lng': lng, 'scanned_at': DateTime.now().toUtc().toIso8601String()},
      ),
    );
  }
}

final deliveryRepositoryProvider = Provider<DeliveryRepository>((ref) {
  final api = ref.watch(apiClientProvider);
  return DeliveryRepositoryImpl(
    api: api,
    remote: DeliveryRemoteDataSource(api),
    local: DeliveryLocalDataSource(ref.watch(localDatabaseProvider)),
  );
});
