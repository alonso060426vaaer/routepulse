import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/env.dart';
import '../network/api_client.dart';
import '../network/api_exception.dart';
import '../network/connectivity.dart';
import '../storage/evidence_storage.dart';
import 'queued_request.dart';
import 'sync_queue.dart';

/// Vacía la cola offline: cada N segundos, cuando vuelve la señal y cuando el conductor lo pide.
class SyncService {
  SyncService({required ApiClient api, required SyncQueue queue, required EvidenceStorage evidence})
      : _api = api,
        _queue = queue,
        _evidence = evidence;

  final ApiClient _api;
  final SyncQueue _queue;
  final EvidenceStorage _evidence;
  final _synced = StreamController<Set<QueueKind>>.broadcast();

  /// Avisa qué tipo de operaciones se enviaron (la ruta se refresca con lo que dice el servidor).
  Stream<Set<QueueKind>> get synced => _synced.stream;

  Timer? _timer;
  bool _running = false;
  DateTime? lastRun;

  void start() {
    _timer ??= Timer.periodic(const Duration(seconds: Env.syncIntervalSeconds), (_) => syncNow());
  }

  Future<SyncReport> syncNow({bool force = false}) async {
    if (_running) return const SyncReport(sent: 0, failed: 0, skipped: true);
    _running = true;
    var sent = 0;
    var failed = 0;
    final kinds = <QueueKind>{};
    try {
      if (force) await _queue.wakeUp();
      final items = await _queue.due();
      for (final item in items) {
        try {
          await _api.execute(item);
          await _queue.remove(item.id);
          await _evidence.delete(item.files.values);
          kinds.add(item.kind);
          sent++;
        } on ApiException catch (e) {
          if (e.isConnectivity) {
            await _queue.scheduleRetry(item, e.message);
            break; // sin señal: no tiene sentido intentar las demás ahora
          } else if (e.type == ApiErrorType.conflict) {
            await _queue.remove(item.id); // el servidor ya la tenía
            await _evidence.delete(item.files.values);
            sent++;
          } else if (e.type == ApiErrorType.unauthorized || e.type == ApiErrorType.config) {
            break; // se reintenta después de volver a ingresar
          } else if (e.type == ApiErrorType.server) {
            await _queue.scheduleRetry(item, e.message);
          } else {
            await _queue.markFailed(item, e.message);
            failed++;
          }
        }
      }
    } finally {
      _running = false;
      lastRun = DateTime.now();
    }
    if (kinds.isNotEmpty && !_synced.isClosed) _synced.add(kinds);
    return SyncReport(sent: sent, failed: failed);
  }

  void dispose() {
    _timer?.cancel();
    _timer = null;
    _synced.close();
  }
}

class SyncReport {
  const SyncReport({required this.sent, required this.failed, this.skipped = false});
  final int sent;
  final int failed;
  final bool skipped;
}

final syncServiceProvider = Provider<SyncService>((ref) {
  final service = SyncService(
    api: ref.watch(apiClientProvider),
    queue: ref.watch(syncQueueProvider),
    evidence: ref.watch(evidenceStorageProvider),
  )..start();
  ref.listen<AsyncValue<bool>>(connectivityProvider, (previous, next) {
    final wasOnline = previous?.asData?.value ?? false;
    if (next.asData?.value == true && !wasOnline) service.syncNow(force: true);
  });
  ref.onDispose(service.dispose);
  return service;
});
